<%@page import="java.sql.*"%>
<%@page import="db.DBConnection"%>
<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@taglib tagdir="/WEB-INF/tags/" prefix="mytag" %>

<mytag:ReadFile />
<mytag:header menu="2" />
<mytag:check_login />

<%
    request.setCharacterEncoding("UTF-8");

    String questionId = request.getParameter("questionId");
    if (questionId == null || questionId.trim().isEmpty()) {
        questionId = request.getParameter("id");
    }
    String cleanQuestionId = (questionId == null) ? "" : questionId.replaceAll("[^0-9]", "");

    String erDiagramDataRaw = request.getParameter("erDiagramData");
    String studentDiagramJson = (erDiagramDataRaw != null && !erDiagramDataRaw.trim().isEmpty())
            ? erDiagramDataRaw.replace("</", "<\\/")
            : "null";

    String dbAnswerData = "null";
    String dbGradingCriteria = "null";
    String dbMaxScore = "0";
    String questionName = "ER Diagram";

    if (!cleanQuestionId.isEmpty()) {
        try (Connection con = DBConnection.getConnection()) {
            if (con != null) {
                int qIdInt = Integer.parseInt(cleanQuestionId);

                try (PreparedStatement psQ = con.prepareStatement("SELECT name, point FROM questions WHERE id = ?")) {
                    psQ.setInt(1, qIdInt);
                    try (ResultSet rsQ = psQ.executeQuery()) {
                        if (rsQ.next()) {
                            if (rsQ.getString("name") != null) questionName = rsQ.getString("name");
                            if (rsQ.getInt("point") > 0) dbMaxScore = String.valueOf(rsQ.getInt("point"));
                        }
                    }
                }

                try (PreparedStatement psA = con.prepareStatement(
                        "SELECT answer_data, grading_criteria, max_score FROM er_diagram_answers WHERE question_id = ?")) {
                    psA.setInt(1, qIdInt);
                    try (ResultSet rsA = psA.executeQuery()) {
                        if (rsA.next()) {
                            String ans = rsA.getString("answer_data");
                            String crit = rsA.getString("grading_criteria");
                            String maxS = rsA.getString("max_score");

                            if (ans != null && !ans.trim().isEmpty()) dbAnswerData = ans.replace("</", "<\\/");
                            if (crit != null && !crit.trim().isEmpty()) dbGradingCriteria = crit.replace("</", "<\\/");
                            if (maxS != null && !maxS.trim().isEmpty()) dbMaxScore = maxS;
                        }
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
%>
<link rel="stylesheet" href="css/pages/ProcessER.css">
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
<link href="https://fonts.googleapis.com/css2?family=Anuphan:wght@300;400;500;600;700&display=swap" rel="stylesheet">


<div class="result-wrapper">
    <!-- แถบสรุปคะแนน -->
    <div class="score-banner">
        <div>
            <h3 class="mb-1 fw-bold text-primary">
                <i class="bi bi-clipboard2-check-fill me-2"></i>ผลการแปลงแผนภาพและตรวจคะแนน ER Diagram
            </h3>
            <div class="text-muted">
                โจทย์: <strong><%= questionName %></strong>
                <% if (!cleanQuestionId.isEmpty()) { %>
                    (Question ID: <strong><%= cleanQuestionId %></strong>)
                <% } %>
            </div>
            <div class="mt-2" id="gradingRuleHint"></div>
        </div>

        <div class="score-pill" id="scorePill">
            <div class="score-number" id="scoreNumber">- / -</div>
            <div class="score-sub" id="scoreSubText">กำลังประมวลผล...</div>
        </div>
    </div>

    <!-- ส่วนใหม่: แปลงจากโหนดก่อนแปลงไปเป็นตาราง (UI ตามภาพ) -->
    <div class="result-card" id="preConvertCard">
        <div class="pre-title">แปลง ER Diagram สำเร็จ</div>
        <div class="pre-subtitle" id="preSubtitleText">แปลงโครงสร้างโหนดและเส้นเชื่อมจากแผนภาพเรียบร้อยแล้ว</div>

        <div class="pre-meta-row">
            <div><strong>รหัสโจทย์:</strong> <span id="metaQuestionId">0</span></div>
            <div><strong>จำนวนโหนด:</strong> <span id="metaNodeCount">0</span></div>
            <div><strong>จำนวนเส้นเชื่อม:</strong> <span id="metaEdgeCount">0</span></div>
            <div><strong>สถานะ:</strong> <span id="metaStatus">READY</span></div>
        </div>

        <div class="pre-alert-info" id="preAlertBox">
            ระบบแปลงข้อความจากโหนดเรียบร้อยแล้ว (ก่อนแปลงเป็นตารางด้านล่าง)
        </div>

        <div class="pre-section-title">เอนทิตีและแอททริบิวต์ (Entities &amp; Attributes)</div>
        <pre class="pre-code-box" id="preEntitiesBox">-</pre>

        <div class="pre-section-title">Composite Attributes</div>
        <pre class="pre-code-box" id="preCompositeBox">-</pre>

        <div class="pre-section-title">ความสัมพันธ์ (Relationships)</div>
        <pre class="pre-code-box" id="preRelationsBox">-</pre>

        <details class="pre-json-details">
            <summary>ดูข้อมูลโครงสร้าง JSON ดิบ (สำหรับระบบตรวจ)</summary>
            <pre class="pre-json-box" id="rawJsonBox">{}</pre>
        </details>

        <div class="mt-3">
            <button type="button" class="btn btn-primary" onclick="goBackToEdit()">
                กลับไปหน้า ER Diagram
            </button>
        </div>
    </div>

    <!-- ตารางที่นักศึกษาวาดได้ (ยังไม่เทียบเฉลย) -->
    <div class="result-card">
        <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-3">
            <h5 class="mb-0 fw-bold">
                <i class="bi bi-diagram-3 me-2 text-primary"></i>ตารางที่แปลงจากแผนภาพของนักศึกษา (ยังไม่เทียบเฉลย)
            </h5>
            <span class="badge bg-light text-dark border" id="studentTableCountBadge">0 ตาราง</span>
        </div>

        <div class="table-scroll">
            <table class="result-grid" id="studentOnlyTable">
                <thead id="studentOnlyTableHead"></thead>
                <tbody id="studentOnlyTableBody"></tbody>
            </table>
        </div>
    </div>

    <!-- ตารางผลการตรวจ -->
    <div class="result-card">
        <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-3">
            <h5 class="mb-0 fw-bold"><i class="bi bi-table me-2 text-primary"></i>ตารางที่แปลงจากแผนภาพ (เทียบกับเฉลยทีละช่อง)</h5>
            <div class="legend-bar mb-0">
                <span class="legend-item"><span class="legend-dot dot-correct"></span> ถูกต้อง (ได้คะแนน)</span>
                <span class="legend-item"><span class="legend-dot dot-wrong"></span> ผิด / ขาด / เกิน (ไม่ได้คะแนน)</span>
            </div>
        </div>

        <div class="table-scroll">
            <table class="result-grid" id="resultTable">
                <thead id="resultTableHead"></thead>
                <tbody id="resultTableBody"></tbody>
            </table>
        </div>

        <div class="mt-4 d-flex gap-2">
            <button type="button" class="btn btn-outline-secondary" onclick="goBackToEdit()">
                <i class="bi bi-arrow-left me-1"></i>กลับไปแก้ไขแผนภาพ
            </button>
        </div>
    </div>
</div>

<script>
(() => {
    // true  = โหมดเทส (เปิดดูหน้า Process_ERdiagram.jsp ชั่วคราว + บันทึกลง DB)
    // false = โหมดใช้งานจริง (ซ่อนหน้านี้ไว้ พอคำนวณและบันทึกลง DB เสร็จ ให้เด้งไป StudentsPart.jsp ทันที)
    const SHOW_PROCESS_PAGE = true;

    if (!SHOW_PROCESS_PAGE) {
        const wrapper = document.querySelector('.result-wrapper');
        if (wrapper) wrapper.style.display = 'none';
    }

    const STUDENT_DIAGRAM = <%= studentDiagramJson %>;
    const ANSWER_KEY_DATA = <%= dbAnswerData %>;
    const GRADING_CRITERIA = <%= dbGradingCriteria %>;
    const QUESTION_ID = '<%= cleanQuestionId %>';

    function cleanAttrName(raw) {
        return String(raw || '')
            .replace(/\s*\((?:pk|ck|fk|unique|pk\s*,\s*fk|fk\s*,\s*unique)\)\s*/gi, '')
            .trim();
    }

    function normalizeKeyDetail(keyDetail) {
        const k = String(keyDetail || 'NORMAL').trim().toUpperCase();
        if (k === 'PK_FK' || k === 'FK_PK') return 'PK_FK';
        if (k === 'FK_UNIQUE') return 'FK_UNIQUE';
        if (k === 'PK') return 'PK';
        if (k === 'CK') return 'CK';
        if (k === 'FK') return 'FK';
        return 'NORMAL';
    }

    function formatColumnDisplay(col) {
        if (!col || !col.name) return '';
        if (col.isComposite && Array.isArray(col.subColumns) && col.subColumns.length > 0) {
            return col.name + '(' + col.subColumns.map(s => s.name).join(', ') + ')';
        }
        const kd = normalizeKeyDetail(col.keyDetail || col.key);
        if (kd === 'PK_FK') return col.name + '(PK, FK)';
        if (kd === 'FK_UNIQUE') return col.name + '(FK, UNIQUE)';
        if (kd === 'PK') return col.name + '(PK)';
        if (kd === 'CK') return col.name + '(CK)';
        if (kd === 'FK') return col.name + '(FK)';
        return col.name;
    }

    // 0. แปลงจากโหนด ER ที่วาด -> ข้อความ 3 ส่วน (Entities & Attributes, Composite, Relationships) ก่อนแปลงเป็นตาราง
    function renderPreConvertSummary(diagram, hasAnswerKey) {
        const nodes = (diagram && Array.isArray(diagram.nodes)) ? diagram.nodes : [];
        const edges = (diagram && Array.isArray(diagram.edges)) ? diagram.edges : [];

        document.getElementById('metaQuestionId').textContent = QUESTION_ID || '0';
        document.getElementById('metaNodeCount').textContent = String(nodes.length);
        document.getElementById('metaEdgeCount').textContent = String(edges.length);
        document.getElementById('metaStatus').textContent = hasAnswerKey ? 'GRADING_MODE' : 'TEST_MODE';
        document.getElementById('rawJsonBox').textContent = JSON.stringify(diagram || {}, null, 2);

        if (nodes.length === 0) {
            document.getElementById('preEntitiesBox').textContent = '-';
            document.getElementById('preCompositeBox').textContent = '-';
            document.getElementById('preRelationsBox').textContent = '-';
            return;
        }

        const nodeMap = new Map();
        const idxMap = new Map();
        const adj = new Map();

        nodes.forEach((n, i) => {
            nodeMap.set(n.id, n);
            idxMap.set(n.id, i + 1);
            adj.set(n.id, []);
        });

        edges.forEach(e => {
            if (adj.has(e.from) && adj.has(e.to)) {
                const lbl = (e.label || '').trim().toUpperCase();
                adj.get(e.from).push({ targetId: e.to, label: lbl });
                adj.get(e.to).push({ targetId: e.from, label: lbl });
            }
        });

        const isEntityType = t => t === 'entity' || t === 'weakEntity';
        const isRelType = t => t === 'relationship' || t === 'identifyingRelationship';
        const isAttrType = t => [
            'attribute', 'primaryKey', 'candidateKey', 'foreignKey',
            'compositeAttribute', 'multiValuedAttribute', 'derivedAttribute'
        ].includes(t);

        const getNodeLabel = (node) => {
            const cleaned = cleanAttrName(node.text || '');
            return cleaned || String(idxMap.get(node.id) || node.id);
        };

        // 1) Entities & Attributes
        const entityLines = [];
        nodes.filter(n => isEntityType(n.type)).forEach(ent => {
            const parts = [getNodeLabel(ent)];
            (adj.get(ent.id) || []).forEach(nb => {
                const attrNode = nodeMap.get(nb.targetId);
                if (!attrNode || !isAttrType(attrNode.type)) return;

                const label = getNodeLabel(attrNode);
                if (attrNode.type === 'primaryKey') {
                    parts.push(label + '(PK)');
                } else if (attrNode.type === 'candidateKey') { 
                    parts.push(label + '(CK)');
                } else if (attrNode.type === 'foreignKey') {
                    const isUnique = attrNode.isUnique || /unique/i.test(attrNode.text || '');
                    parts.push(isUnique ? (label + '(FK,UNIQUE)') : (label + '(FK)'));
                } else {
                    parts.push(label);
                }
            });
            entityLines.push(parts.join(','));
        });

        // 2) Composite Attributes (รองรับตัวแม่เป็นทั้ง compositeAttribute และ attribute ที่มีลูกเชื่อมอยู่)
        const compLines = [];
        nodes.forEach(n => {
            if (n.type !== 'compositeAttribute' && n.type !== 'attribute') return;

            const neighbors = (adj.get(n.id) || [])
                .map(nb => nodeMap.get(nb.targetId))
                .filter(Boolean);

            const hasEntityParent = neighbors.some(nb => isEntityType(nb.type));
            const subAttrs = neighbors.filter(nb => isAttrType(nb.type));

            const isCompositeParent =
                n.type === 'compositeAttribute' ||
                (n.type === 'attribute' && hasEntityParent && subAttrs.length > 0);

            if (!isCompositeParent) return;

            const parts = [getNodeLabel(n)];
            subAttrs.forEach(sub => {
                parts.push(getNodeLabel(sub));
            });
            compLines.push(parts.join(','));
        });

        // 3) Relationships (รูปแบบ Entity1,Card1,Rel,Card2,Entity2 ตามภาพ)
        const relLines = [];
        nodes.filter(n => isRelType(n.type)).forEach(rel => {
            const connected = (adj.get(rel.id) || [])
                .map(nb => ({ node: nodeMap.get(nb.targetId), card: nb.label || '' }))
                .filter(item => item.node && isEntityType(item.node.type));

            const relLabel = getNodeLabel(rel);

            if (connected.length === 2) {
                const e1 = connected[0];
                const e2 = connected[1];
                relLines.push([
                    getNodeLabel(e1.node),
                    e1.card || '1',
                    relLabel,
                    e2.card || '1',
                    getNodeLabel(e2.node)
                ].join(','));
            } else if (connected.length > 0) {
                const parts = [relLabel];
                connected.forEach(item => {
                    parts.push(getNodeLabel(item.node) + (item.card ? '(' + item.card + ')' : ''));
                });
                relLines.push(parts.join(','));
            }
        });

        document.getElementById('preEntitiesBox').textContent = entityLines.length > 0 ? entityLines.join('\n') : '-';
        document.getElementById('preCompositeBox').textContent = compLines.length > 0 ? compLines.join('\n') : '-';
        document.getElementById('preRelationsBox').textContent = relLines.length > 0 ? relLines.join('\n') : '-';
    }

    // 1. แปลง ER Diagram (nodes + edges) ของนักศึกษา -> โครงสร้างตารางเหมือนหน้าเฉลย
    function convertDiagramToTables(diagram) {
        if (!diagram || !Array.isArray(diagram.nodes)) return [];

        const nodeMap = new Map();
        const adj = new Map();

        diagram.nodes.forEach(n => {
            nodeMap.set(n.id, n);
            adj.set(n.id, []);
        });

        (diagram.edges || []).forEach(e => {
            if (adj.has(e.from) && adj.has(e.to)) {
                adj.get(e.from).push({ targetId: e.to, label: (e.label || '').trim().toUpperCase() });
                adj.get(e.to).push({ targetId: e.from, label: (e.label || '').trim().toUpperCase() });
            }
        });

        const isEntityType = t => t === 'entity' || t === 'weakEntity';
        const isRelType = t => t === 'relationship' || t === 'identifyingRelationship';
        const isAttrType = t => [
            'attribute', 'primaryKey', 'candidateKey', 'foreignKey',
            'compositeAttribute', 'multiValuedAttribute', 'derivedAttribute'
        ].includes(t);

        const tablesMap = new Map(); // entityNodeId -> { name, columns: [] }
        const extraTables = [];
        const pendingMultiValued = []; // เก็บ Multi-valued เพื่อรอสร้างตารางแยก

        function addOrMergeColumn(tableObj, col) {
            const lower = col.name.toLowerCase();
            const existing = tableObj.columns.find(c => c.name.toLowerCase() === lower);
            if (!existing) {
                tableObj.columns.push(col);
                return;
            }
            // ถ้ารวม PK + FK เข้าด้วยกันให้กลายเป็น PK_FK
            const cur = normalizeKeyDetail(existing.keyDetail);
            const inc = normalizeKeyDetail(col.keyDetail);
            if ((cur === 'PK' && (inc === 'FK' || inc === 'FK_UNIQUE')) ||
                ((cur === 'FK' || cur === 'FK_UNIQUE') && inc === 'PK') ||
                inc === 'PK_FK') {
                existing.keyDetail = 'PK_FK';
                existing.key = 'PK_FK';
            } else if (cur === 'NORMAL' && inc !== 'NORMAL') {
                existing.keyDetail = inc;
                existing.key = inc === 'FK_UNIQUE' ? 'FK' : inc;
            }
        }

        function compareTableNames(nameA, nameB) {
            const numA = Number(nameA);
            const numB = Number(nameB);
            if (!isNaN(numA) && !isNaN(numB) && nameA !== '' && nameB !== '') {
                return numA - numB;
            }
            return String(nameA).localeCompare(String(nameB), undefined, { sensitivity: 'base' });
        }

        const getPKs = tbl => tbl.columns.filter(col => col.keyDetail === 'PK' || col.keyDetail === 'PK_FK');

        // สร้างตารางจาก Entity ทั้งหมด
        diagram.nodes.filter(n => isEntityType(n.type)).forEach(entityNode => {
            const entityName = (entityNode.text || '').trim();
            if (!entityName) return;

            const tableObj = { name: entityName, columns: [] };
            const neighbors = adj.get(entityNode.id) || [];

            neighbors.forEach(nb => {
                const attrNode = nodeMap.get(nb.targetId);
                if (!attrNode || !isAttrType(attrNode.type)) return;

                // ข้าม Derived Attribute ไม่ต้องเพิ่มลงตาราง
                if (attrNode.type === 'derivedAttribute') return;

                const rawText = (attrNode.text || '').trim();
                const name = cleanAttrName(rawText);
                if (!name) return;

                // แยก Multi-Valued Attribute ไว้สร้างตารางใหม่
                if (attrNode.type === 'multiValuedAttribute') {
                    pendingMultiValued.push({ entityNodeId: entityNode.id, attrName: name });
                    return;
                }

                // เช็กลูกของ Composite (รองรับทั้งกล่อง compositeAttribute และกล่อง attribute ปกติที่มีลูกเชื่อมอยู่)
                const compSubNodes = (adj.get(attrNode.id) || [])
                    .map(cnb => nodeMap.get(cnb.targetId))
                    .filter(subNode => subNode && subNode.id !== entityNode.id && isAttrType(subNode.type));

                const isCompositeParent = attrNode.type === 'compositeAttribute' ||
                    (attrNode.type === 'attribute' && compSubNodes.length > 0);

                if (isCompositeParent) {
                    compSubNodes.forEach(subNode => {
                        if (subNode.type === 'derivedAttribute') return;

                        const subRawText = (subNode.text || '').trim();
                        const subName = cleanAttrName(subRawText);
                        if (!subName) return;

                        let subKeyDetail = 'NORMAL';
                        if (subNode.type === 'primaryKey') {
                            subKeyDetail = 'PK';
                        } else if (subNode.type === 'candidateKey') { 
                            subKeyDetail = 'CK';
                        } else if (subNode.type === 'foreignKey') {
                            const hasSubUnique = /unique/i.test(subRawText);
                            subKeyDetail = (subNode.isUnique || hasSubUnique) ? 'FK_UNIQUE' : 'FK';
                        }

                        addOrMergeColumn(tableObj, {
                            name: subName,
                            key: subKeyDetail === 'FK_UNIQUE' ? 'FK' : subKeyDetail,
                            keyDetail: subKeyDetail,
                            isComposite: false,
                            fromComposite: true,
                            subColumns: []
                        });
                    });
                    return; // ข้ามตัวแม่ ไม่ต้องเพิ่มลงตาราง
                }

                let keyDetail = 'NORMAL';
                if (attrNode.type === 'primaryKey') {
                    keyDetail = 'PK';
                } else if (attrNode.type === 'candidateKey') { 
                    keyDetail = 'CK';
                } else if (attrNode.type === 'foreignKey') {
                    const hasUniqueText = /unique/i.test(rawText);
                    keyDetail = (attrNode.isUnique || hasUniqueText) ? 'FK_UNIQUE' : 'FK';
                }

                addOrMergeColumn(tableObj, {
                    name: name,
                    key: keyDetail === 'FK_UNIQUE' ? 'FK' : keyDetail,
                    keyDetail: keyDetail,
                    isComposite: false,
                    subColumns: []
                });
            });

            tablesMap.set(entityNode.id, tableObj);
        });

        // สร้างตารางใหม่สำหรับ Multi-Valued Attribute (ดึง PK แม่เป็น PK_FK + ตัวมันเองเป็น PK)
        pendingMultiValued.forEach(item => {
            const parentTable = tablesMap.get(item.entityNodeId);
            if (!parentTable) return;

            const mvTable = { name: item.attrName, columns: [] };
            getPKs(parentTable).forEach(pk => {
                addOrMergeColumn(mvTable, { name: pk.name, key: 'PK_FK', keyDetail: 'PK_FK' });
            });
            addOrMergeColumn(mvTable, { name: item.attrName, key: 'PK', keyDetail: 'PK' });
            extraTables.push(mvTable);
        });

        // แปลง Relationship (1:1, 1:M, M:N, N-ary, Recursive, Identifying)
        diagram.nodes.filter(n => isRelType(n.type)).forEach(relNode => {
            const relNeighbors = adj.get(relNode.id) || [];
            const connectedEntities = [];
            const relAttrs = [];

            relNeighbors.forEach(nb => {
                const target = nodeMap.get(nb.targetId);
                if (!target) return;
                if (isEntityType(target.type) && tablesMap.has(target.id)) {
                    connectedEntities.push({
                        node: target,
                        table: tablesMap.get(target.id),
                        card: nb.label || ''
                    });
                } else if (isAttrType(target.type)) {
                    // ข้าม Derived และรองรับ Surrogate Key (PK) / FK บนความสัมพันธ์
                    if (target.type === 'derivedAttribute') return;
                    const rawText = (target.text || '').trim();
                    const aName = cleanAttrName(rawText);
                    if (!aName) return;

                    let aKeyDetail = 'NORMAL';
                    if (target.type === 'primaryKey') {
                        aKeyDetail = 'PK';
                    } else if (target.type === 'candidateKey') { 
                        aKeyDetail = 'CK';
                    } else if (target.type === 'foreignKey') {
                        const hasUnique = target.isUnique || /unique/i.test(rawText);
                        aKeyDetail = hasUnique ? 'FK_UNIQUE' : 'FK';
                    }
                    relAttrs.push({
                        name: aName,
                        key: aKeyDetail === 'FK_UNIQUE' ? 'FK' : aKeyDetail,
                        keyDetail: aKeyDetail
                    });
                }
            });

            const isMany = c => c === 'M' || c === 'N';

            // คงเดิม: N-ary (>= 3 Entity) ดึง PK เป็น FK เหมือนเดิม
            if (connectedEntities.length >= 3) {
                const relName = (relNode.text || '').trim()
                    || connectedEntities.map(e => e.table.name).join('_');
                const jTable = { name: relName, columns: [] };

                connectedEntities.forEach(ent => {
                    getPKs(ent.table).forEach(pk => {
                        addOrMergeColumn(jTable, { name: pk.name, key: 'FK', keyDetail: 'FK' });
                    });
                });
                relAttrs.forEach(a => addOrMergeColumn(jTable, a));
                extraTables.push(jTable);

            } else if (connectedEntities.length === 2) {
                const e1 = connectedEntities[0];
                const e2 = connectedEntities[1];
                const c1 = e1.card;
                const c2 = e2.card;

                // Recursive Relationship (เส้นเชื่อมวนกลับเข้า Entity เดิม)
                if (e1.node.id === e2.node.id) {
                    const recColName = (relNode.text || '').trim();
                    if (recColName) {
                        addOrMergeColumn(e1.table, { name: recColName, key: 'NORMAL', keyDetail: 'NORMAL' });
                    }
                    relAttrs.forEach(a => addOrMergeColumn(e1.table, a));
                    return;
                }

                // Identifying Relationship (Strong -> Weak Entity) กรณีไม่ได้ระบุ 1/M
                if (relNode.type === 'identifyingRelationship' && (!c1 || !c2)) {
                    const strong = e1.node.type === 'weakEntity' ? e2 : e1;
                    const weak = e1.node.type === 'weakEntity' ? e1 : e2;
                    getPKs(strong.table).forEach(pk => {
                        addOrMergeColumn(weak.table, { name: pk.name, key: 'FK', keyDetail: 'FK' });
                    });
                    relAttrs.forEach(a => addOrMergeColumn(weak.table, a));
                    return;
                }

                if (isMany(c1) && isMany(c2)) {
                    // คงเดิม: M:N ดึง PK เป็น FK เหมือนเดิม
                    const relName = (relNode.text || '').trim() || (e1.table.name + '_' + e2.table.name);
                    const jTable = { name: relName, columns: [] };
                    getPKs(e1.table).forEach(pk => addOrMergeColumn(jTable, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                    getPKs(e2.table).forEach(pk => addOrMergeColumn(jTable, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                    relAttrs.forEach(a => addOrMergeColumn(jTable, a));
                    extraTables.push(jTable);
                } else if (c1 === '1' && isMany(c2)) {
                    // ย้าย FK + relAttrs ไปฝั่ง M (e2)
                    getPKs(e1.table).forEach(pk => addOrMergeColumn(e2.table, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                    relAttrs.forEach(a => addOrMergeColumn(e2.table, a));
                } else if (isMany(c1) && c2 === '1') {
                    // ย้าย FK + relAttrs ไปฝั่ง M (e1)
                    getPKs(e2.table).forEach(pk => addOrMergeColumn(e1.table, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                    relAttrs.forEach(a => addOrMergeColumn(e1.table, a));
                } else if (c1 === '1' && c2 === '1') {
                    // 1:1 -> ใส่ FK ที่ตารางที่มีหมายเลข/ชื่อน้อยกว่า และใช้ชนิดคีย์เป็น FK
                    const receiver = compareTableNames(e1.table.name, e2.table.name) <= 0 ? e1 : e2;
                    const donor = receiver === e1 ? e2 : e1;

                    getPKs(donor.table).forEach(pk => addOrMergeColumn(receiver.table, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                    relAttrs.forEach(a => addOrMergeColumn(receiver.table, a));
                }
            }
        });

        return Array.from(tablesMap.values()).concat(extraTables);
    }
    // 2. ตรวจคะแนนแบบรายช่อง (Entity ก่อน -> ลูป Attribute -> เช็คชนิด Key)
    function gradePerCell(answerTables, studentTables, scorePerCell) {
        const unit = Math.max(0.5, parseFloat(scorePerCell) || 1);
        const studentMap = new Map();
        const usedStudentEntities = new Set();

        studentTables.forEach(st => {
            if (st && st.name) {
                studentMap.set(st.name.trim().toLowerCase(), st);
            }
        });

        let earnedScore = 0;
        let maxScore = 0;
        let correctCells = 0;
        let totalCells = 0;
        let penaltyScore = 0; 
        let extraCount = 0;
        const gradedRows = [];

        answerTables.forEach(keyTable => {
            const entityName = (keyTable.name || '').trim();
            if (!entityName) return;

            const keyCols = keyTable.columns || [];
            const rowTotalCells = 1 + keyCols.length;
            totalCells += rowTotalCells;
            maxScore += rowTotalCells * unit;

            const stTable = studentMap.get(entityName.toLowerCase());

            if (!stTable) {
                const cells = [{
                    text: entityName,
                    status: 'wrong',
                    note: 'ไม่พบ Entity นี้ในแผนภาพ (ทั้งแถว 0 คะแนน)'
                }];
                keyCols.forEach(kc => {
                    cells.push({
                        text: formatColumnDisplay(kc),
                        status: 'wrong',
                        note: 'ไม่ได้คะแนน (Entity ผิด)'
                    });
                });
                const expectedAttrNames = new Set(keyCols.map(kc => (kc.name || '').trim().toLowerCase()));
                (stTable.columns || []).forEach(sc => {
                    const scName = (sc && sc.name) ? sc.name.trim().toLowerCase() : '';
                    if (!scName || expectedAttrNames.has(scName)) return;

                    extraCount += 1;
                    penaltyScore += unit;
                    cells.push({
                        text: formatColumnDisplay(sc),
                        status: 'wrong',
                        note: 'Attribute เกิน (-' + unit + ' คะแนน)'
                    });
                });
                gradedRows.push({ cells: cells });
                return;
            }

            usedStudentEntities.add(entityName.toLowerCase());
            earnedScore += unit;
            correctCells += 1;

            const stAttrMap = new Map();
            (stTable.columns || []).forEach(sc => {
                if (sc && sc.name) stAttrMap.set(sc.name.trim().toLowerCase(), sc);
            });

            const cells = [{
                text: stTable.name,
                status: 'correct',
                note: '+' + unit + ' คะแนน'
            }];

            keyCols.forEach(kc => {
                const attrName = (kc.name || '').trim();
                const expectedKey = normalizeKeyDetail(kc.keyDetail || kc.key);
                const stAttr = stAttrMap.get(attrName.toLowerCase());

                if (!stAttr) {
                    cells.push({
                        text: formatColumnDisplay(kc),
                        status: 'wrong',
                        note: 'ขาด Attribute นี้'
                    });
                    return;
                }

                const studentKey = normalizeKeyDetail(stAttr.keyDetail || stAttr.key);
                const isKeyCorrect = (studentKey === expectedKey);

                if (isKeyCorrect) {
                    earnedScore += unit;
                    correctCells += 1;
                    cells.push({
                        text: formatColumnDisplay(stAttr),
                        status: 'correct',
                        note: '+' + unit + ' คะแนน'
                    });
                } else {
                    cells.push({
                        text: formatColumnDisplay(stAttr),
                        status: 'wrong',
                        note: 'ชนิดคีย์ไม่ตรง (ควรเป็น ' + (expectedKey === 'NORMAL' ? 'Attribute ทั่วไป' : expectedKey) + ')'
                    });
                }
            });

            gradedRows.push({ cells: cells });
        });

        studentTables.forEach(st => {
            if (!st || !st.name) return;
            if (!usedStudentEntities.has(st.name.trim().toLowerCase())) {
                extraCount += 1;
                penaltyScore += unit;

                const cells = [{
                    text: st.name,
                    status: 'wrong',
                    note: 'Entity เกิน (-' + unit + ' คะแนน)'
                }];
                (st.columns || []).forEach(sc => {
                    extraCount += 1;
                    penaltyScore += unit; 
                    cells.push({
                        text: formatColumnDisplay(sc),
                        status: 'wrong',
                        note: 'Attribute เกิน (-' + unit + ' คะแนน)'
                    });
                });
                gradedRows.push({ cells: cells });
            }
        });

        const finalScore = Math.max(0, earnedScore - penaltyScore);

        return {
            earnedScore: Number(finalScore.toFixed(2)),
            rawEarnedScore: Number(earnedScore.toFixed(2)),
            penaltyScore: Number(penaltyScore.toFixed(2)),
            extraCount: extraCount,
            maxScore: Number(maxScore.toFixed(2)),
            correctCells: correctCells,
            totalCells: totalCells,
            rows: gradedRows
        };
    }

    // 3. แสดงผลส่วนแปลงจากโหนด + ตาราง + คะแนน (หักคะแนนจุดที่วาดเกินครบทุกกรณี)
    function renderResult() {
        const thead = document.getElementById('resultTableHead');
        const tbody = document.getElementById('resultTableBody');
        const scoreNumber = document.getElementById('scoreNumber');
        const scoreSubText = document.getElementById('scoreSubText');
        const hintEl = document.getElementById('gradingRuleHint');

        const answerTables = (ANSWER_KEY_DATA && Array.isArray(ANSWER_KEY_DATA.tables)) ? ANSWER_KEY_DATA.tables : [];
        const hasAnswerKey = answerTables.length > 0;

        if (!STUDENT_DIAGRAM || !Array.isArray(STUDENT_DIAGRAM.nodes)) {
            renderPreConvertSummary(null, hasAnswerKey);
            renderStudentOnlyTable([]);
            scoreNumber.textContent = '0 / 0';
            scoreSubText.textContent = 'ไม่พบข้อมูลแผนภาพที่ส่งมา';
            tbody.innerHTML = '<tr><td class="text-center text-danger py-4">ไม่พบข้อมูล ER Diagram กรุณากลับไปวาดและกด Submit ใหม่</td></tr>';
            return;
        }

        // แสดงผลส่วนแปลงจากโหนดก่อนเป็นตาราง
        renderPreConvertSummary(STUDENT_DIAGRAM, hasAnswerKey);

        const studentTables = convertDiagramToTables(STUDENT_DIAGRAM);
        renderStudentOnlyTable(studentTables);
        const scorePerCell = (GRADING_CRITERIA && GRADING_CRITERIA.scorePerCell) ? GRADING_CRITERIA.scorePerCell : 1;

        let rowsToRender = [];

        if (hasAnswerKey) {
            const result = gradePerCell(answerTables, studentTables, scorePerCell);

            // --- คำนวณการหักคะแนนจากโหนดและเส้นเชื่อมที่วาดเกินทุกกรณี ---
            const nodes = Array.isArray(STUDENT_DIAGRAM.nodes) ? STUDENT_DIAGRAM.nodes : [];
            const edges = Array.isArray(STUDENT_DIAGRAM.edges) ? STUDENT_DIAGRAM.edges : [];

            const expectedEntities = answerTables.length;
            const expectedAttrs = answerTables.reduce((sum, t) => sum + (t.columns || []).length, 0);
            const expectedRels = Array.isArray(ANSWER_KEY_DATA.relationships) ? ANSWER_KEY_DATA.relationships.length : 0;

            const studentEntityNodes = nodes.filter(n => n.type === 'entity' || n.type === 'weakEntity').length;
            const studentRelNodes = nodes.filter(n => n.type === 'relationship' || n.type === 'identifyingRelationship').length;
            const studentAttrNodes = nodes.filter(n =>
                ['attribute', 'primaryKey', 'candidateKey', 'foreignKey', 'compositeAttribute', 'multiValuedAttribute', 'derivedAttribute'].includes(n.type)
            ).length;

            const expectedEdges = expectedAttrs + (expectedRels * 2);

            const extraEntityNodes = Math.max(0, studentEntityNodes - expectedEntities);
            const extraRelNodes = Math.max(0, studentRelNodes - expectedRels);
            const extraAttrNodes = Math.max(0, studentAttrNodes - expectedAttrs);
            const extraEdges = Math.max(0, edges.length - expectedEdges);

            // กันนับซ้ำระหว่างตาราง (gradePerCell) กับโหนดจริง: ใช้ค่าที่มากกว่า
            const totalExtraNodes = Math.max(
                result.extraCount,
                extraEntityNodes + extraAttrNodes + extraRelNodes
            );
            const totalExtraItems = totalExtraNodes + extraEdges;
            const totalPenalty = Number((totalExtraItems * scorePerCell).toFixed(2));

            // คะแนนสุทธิ (หักแล้วไม่ต่ำกว่า 0)
            const rawEarned = (typeof result.rawEarnedScore === 'number') ? result.rawEarnedScore : result.earnedScore;
            const finalEarnedScore = Math.max(0, Number((rawEarned - totalPenalty).toFixed(2)));
            result.earnedScore = finalEarnedScore;

            scoreNumber.textContent = finalEarnedScore + ' / ' + result.maxScore + ' คะแนน';
            scoreSubText.textContent =
                'ถูก ' + result.correctCells + ' จาก ' + result.totalCells + ' ช่อง'
                + (totalPenalty > 0
                    ? ' (หักวาดเกิน ' + totalExtraItems + ' จุด = -' + totalPenalty + ' คะแนน)'
                    : ' (ช่องละ ' + scorePerCell + ' คะแนน)');

            hintEl.innerHTML = '<span class="badge bg-light text-dark border">เกณฑ์ตรวจ: เช็ค Entity ก่อน → ลูปเช็ค Attribute และชนิดคีย์ทีละช่อง (วาดเกินหักจุดละ ' + scorePerCell + ' คะแนน)</span> '
                             + '<span id="saveScoreBadge" class="badge bg-warning text-dark ms-1">กำลังบันทึกคะแนน...</span>';
            rowsToRender = result.rows;

            if (QUESTION_ID) {
                const params = new URLSearchParams();
                params.append('questionId', QUESTION_ID);
                params.append('score', String(finalEarnedScore));
                params.append('maxScore', String(result.maxScore));
                params.append('answerData', JSON.stringify(STUDENT_DIAGRAM));

                fetch('SaveSubmission_ERDiagram.jsp', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8' },
                    body: params.toString()
                })
                .then(res => res.json())
                .then(resData => {
                    const badge = document.getElementById('saveScoreBadge');
                    if (resData.success) {
                        if (badge) {
                            badge.className = 'badge bg-success ms-1';
                            badge.textContent = 'บันทึกคะแนนลงระบบแล้ว';
                        }
                        if (!SHOW_PROCESS_PAGE) {
                            window.location.replace('StudentsPart.jsp');
                        }
                    } else {
                        if (badge) {
                            badge.className = 'badge bg-danger ms-1';
                            badge.textContent = resData.message || 'บันทึกคะแนนไม่สำเร็จ';
                        }
                        if (!SHOW_PROCESS_PAGE) {
                            alert(resData.message || 'บันทึกคะแนนไม่สำเร็จ');
                            window.location.replace('StudentsPart.jsp');
                        }
                    }
                })
                .catch(err => {
                    console.error('Save score error:', err);
                    const badge = document.getElementById('saveScoreBadge');
                    if (badge) {
                        badge.className = 'badge bg-danger ms-1';
                        badge.textContent = 'เชื่อมต่อเซิร์ฟเวอร์ไม่สำเร็จ';
                    }
                });
            }
        } else {
            scoreNumber.textContent = 'ยังไม่มีเฉลย';
            scoreSubText.textContent = 'แปลงได้ ' + studentTables.length + ' ตาราง';
            rowsToRender = studentTables.map(t => ({
                cells: [{ text: t.name, status: 'neutral', note: 'Entity' }].concat(
                    (t.columns || []).map(c => ({ text: formatColumnDisplay(c), status: 'neutral', note: '' }))
                )
            }));
        }

        const maxCols = Math.max(
            5,
            ...rowsToRender.map(r => Math.max(0, r.cells.length - 1))
        );

        let headHtml = '<tr><th class="entity-col">Entity</th>';
        for (let i = 1; i <= maxCols; i++) {
            headHtml += '<th>C' + i + '</th>';
        }
        headHtml += '</tr>';
        thead.innerHTML = headHtml;

        if (rowsToRender.length === 0) {
            tbody.innerHTML = '<tr><td colspan="' + (maxCols + 1) + '" class="text-center py-4 text-muted">ไม่พบ Entity ในแผนภาพที่ส่งมา</td></tr>';
            return;
        }

        let bodyHtml = '';
        rowsToRender.forEach(row => {
            bodyHtml += '<tr>';
            for (let i = 0; i <= maxCols; i++) {
                const cell = row.cells[i];
                if (!cell) {
                    bodyHtml += '<td class="cell-empty">-</td>';
                } else {
                    const cls = cell.status === 'correct' ? 'cell-correct'
                              : cell.status === 'wrong' ? 'cell-wrong'
                              : '';
                    bodyHtml += '<td class="' + cls + '">'
                              + escapeHtml(cell.text)
                              + (cell.note ? '<span class="cell-note">' + escapeHtml(cell.note) + '</span>' : '')
                              + '</td>';
                }
            }
            bodyHtml += '</tr>';
        });
        tbody.innerHTML = bodyHtml;
    }

    function escapeHtml(str) {
        return String(str || '')
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;');
    }

    window.goBackToEdit = function () {
        if (STUDENT_DIAGRAM) {
            const draftKey = 'er-diagram-draft-' + (QUESTION_ID || 'new');
            sessionStorage.setItem(draftKey, JSON.stringify(STUDENT_DIAGRAM));
        }
        const targetUrl = QUESTION_ID
            ? 'Design_ERdiagram.jsp?questionId=' + encodeURIComponent(QUESTION_ID) + '&mode=student'
            : 'Design_ERdiagram.jsp';
        window.location.href = targetUrl;
    };

    // 2.5 แสดงตารางที่นักศึกษาวาดได้โดยตรง (ยังไม่เทียบเฉลย)
    function renderStudentOnlyTable(studentTables) {
        const thead = document.getElementById('studentOnlyTableHead');
        const tbody = document.getElementById('studentOnlyTableBody');
        const countBadge = document.getElementById('studentTableCountBadge');
        if (!thead || !tbody) return;

        const tables = Array.isArray(studentTables) ? studentTables : [];
        if (countBadge) {
            countBadge.textContent = tables.length + ' ตาราง';
        }

        const maxCols = Math.max(
            5,
            ...tables.map(t => (t.columns || []).length)
        );

        let headHtml = '<tr><th class="entity-col">Entity</th>';
        for (let i = 1; i <= maxCols; i++) {
            headHtml += '<th>C' + i + '</th>';
        }
        headHtml += '</tr>';
        thead.innerHTML = headHtml;

        if (tables.length === 0) {
            tbody.innerHTML = '<tr><td colspan="' + (maxCols + 1) + '" class="text-center py-4 text-muted">ไม่พบ Entity ในแผนภาพที่ส่งมา</td></tr>';
            return;
        }

        let bodyHtml = '';
        tables.forEach(t => {
            const cols = t.columns || [];
            bodyHtml += '<tr>';
            bodyHtml += '<td>' + escapeHtml(t.name) + '</td>';
            for (let i = 0; i < maxCols; i++) {
                const col = cols[i];
                if (!col) {
                    bodyHtml += '<td class="cell-empty">-</td>';
                } else {
                    bodyHtml += '<td>' + escapeHtml(formatColumnDisplay(col)) + '</td>';
                }
            }
            bodyHtml += '</tr>';
        });
        tbody.innerHTML = bodyHtml;
    }

    renderResult();
})();
</script>