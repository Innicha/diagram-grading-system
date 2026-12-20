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

<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
<link href="https://fonts.googleapis.com/css2?family=Anuphan:wght@300;400;500;600;700&display=swap" rel="stylesheet">

<style>
    body {
        font-family: 'Anuphan', sans-serif;
        background-color: #f4f6fb;
    }
    .result-wrapper {
        max-width: 1320px;
        margin: 24px auto;
        padding: 0 16px;
    }
    .score-banner {
        background: #ffffff;
        border-radius: 14px;
        padding: 20px 24px;
        box-shadow: 0 4px 16px rgba(15, 23, 42, 0.06);
        border: 1px solid #e2e8f0;
        display: flex;
        align-items: center;
        justify-content: space-between;
        flex-wrap: wrap;
        gap: 16px;
        margin-bottom: 20px;
    }
    .score-pill {
        background: #eff6ff;
        border: 2px solid #3b82f6;
        color: #1d4ed8;
        border-radius: 12px;
        padding: 12px 24px;
        text-align: center;
        min-width: 200px;
    }
    .score-pill .score-number {
        font-size: 2rem;
        font-weight: 700;
        line-height: 1.1;
    }
    .score-pill .score-sub {
        font-size: 0.9rem;
        color: #475569;
    }
    .result-card {
        background: #ffffff;
        border-radius: 14px;
        padding: 20px;
        box-shadow: 0 4px 16px rgba(15, 23, 42, 0.06);
        border: 1px solid #e2e8f0;
        margin-bottom: 20px;
    }
    .legend-bar {
        display: flex;
        gap: 16px;
        flex-wrap: wrap;
        margin-bottom: 14px;
        font-size: 0.9rem;
    }
    .legend-item {
        display: inline-flex;
        align-items: center;
        gap: 6px;
    }
    .legend-dot {
        width: 14px;
        height: 14px;
        border-radius: 4px;
        display: inline-block;
    }
    .dot-correct { background: #dcfce7; border: 1.5px solid #16a34a; }
    .dot-wrong { background: #fee2e2; border: 1.5px solid #dc2626; }
    .dot-neutral { background: #f8fafc; border: 1.5px solid #cbd5e1; }

    .table-scroll {
        overflow-x: auto;
    }
    .result-grid {
        width: 100%;
        border-collapse: collapse;
        font-size: 0.95rem;
    }
    .result-grid th, .result-grid td {
        border: 1px solid #cbd5e1;
        padding: 10px 12px;
        min-width: 110px;
        vertical-align: middle;
    }
    .result-grid th {
        background: #1e3a8a;
        color: #ffffff;
        text-align: center;
        font-weight: 600;
    }
    .result-grid th.entity-col {
        min-width: 160px;
        background: #0f172a;
    }
    .cell-correct {
        background-color: #dcfce7 !important;
        color: #166534 !important;
        font-weight: 600;
        border-color: #86efac !important;
    }
    .cell-wrong {
        background-color: #fee2e2 !important;
        color: #991b1b !important;
        font-weight: 600;
        border-color: #fca5a5 !important;
    }
    .cell-empty {
        background-color: #f8fafc;
        color: #94a3b8;
        text-align: center;
    }
    .cell-note {
        display: block;
        font-size: 0.75rem;
        font-weight: 400;
        margin-top: 3px;
        opacity: 0.9;
    }
</style>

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
    const STUDENT_DIAGRAM = <%= studentDiagramJson %>;
    const ANSWER_KEY_DATA = <%= dbAnswerData %>;
    const GRADING_CRITERIA = <%= dbGradingCriteria %>;
    const QUESTION_ID = '<%= cleanQuestionId %>';

    function cleanAttrName(raw) {
        return String(raw || '')
            .replace(/\s*\((?:pk|fk|unique|pk\s*,\s*fk|fk\s*,\s*unique)\)\s*/gi, '')
            .trim();
    }

    function normalizeKeyDetail(keyDetail) {
        const k = String(keyDetail || 'NORMAL').trim().toUpperCase();
        if (k === 'PK_FK' || k === 'FK_PK') return 'PK_FK';
        if (k === 'FK_UNIQUE') return 'FK_UNIQUE';
        if (k === 'PK') return 'PK';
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
        if (kd === 'FK') return col.name + '(FK)';
        return col.name;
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
            'attribute', 'primaryKey', 'foreignKey',
            'compositeAttribute', 'multiValuedAttribute', 'derivedAttribute'
        ].includes(t);

        const tablesMap = new Map(); // entityNodeId -> { name, columns: [] }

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
                ((cur === 'FK' || cur === 'FK_UNIQUE') && inc === 'PK')) {
                existing.keyDetail = 'PK_FK';
                existing.key = 'PK_FK';
            } else if (cur === 'NORMAL' && inc !== 'NORMAL') {
                existing.keyDetail = inc;
                existing.key = inc === 'FK_UNIQUE' ? 'FK' : inc;
            }
        }

        // สร้างตารางจาก Entity ทั้งหมด
        diagram.nodes.filter(n => isEntityType(n.type)).forEach(entityNode => {
            const entityName = (entityNode.text || '').trim();
            if (!entityName) return;

            const tableObj = { name: entityName, columns: [] };
            const neighbors = adj.get(entityNode.id) || [];

            neighbors.forEach(nb => {
                const attrNode = nodeMap.get(nb.targetId);
                if (!attrNode || !isAttrType(attrNode.type)) return;

                const rawText = (attrNode.text || '').trim();
                const name = cleanAttrName(rawText);
                if (!name) return;

                let keyDetail = 'NORMAL';
                if (attrNode.type === 'primaryKey') {
                    keyDetail = 'PK';
                } else if (attrNode.type === 'foreignKey') {
                    const hasUniqueText = /unique/i.test(rawText);
                    keyDetail = (attrNode.isUnique || hasUniqueText) ? 'FK_UNIQUE' : 'FK';
                }

                // ถ้าเป็น Composite Attribute ให้แตกเอาเฉพาะลูก (เช่น 6, 7, 8, 9) ใส่ในตาราง และไม่เอาตัวแม่ (5)
                if (attrNode.type === 'compositeAttribute') {
                    const compNeighbors = adj.get(attrNode.id) || [];
                    compNeighbors.forEach(cnb => {
                        const subNode = nodeMap.get(cnb.targetId);
                        if (!subNode || subNode.id === entityNode.id || !isAttrType(subNode.type)) return;

                        const subRawText = (subNode.text || '').trim();
                        const subName = cleanAttrName(subRawText);
                        if (!subName) return;

                        let subKeyDetail = 'NORMAL';
                        if (subNode.type === 'primaryKey') {
                            subKeyDetail = 'PK';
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
                    return; // ข้ามตัวแม่ (5) ไม่ต้องเพิ่มลงตาราง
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

        // แปลง Relationship (1:1, 1:M, M:N) เป็น FK หรือ Junction Table
        const extraTables = [];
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
                    const aName = cleanAttrName(target.text);
                    if (aName) relAttrs.push({ name: aName, key: 'NORMAL', keyDetail: 'NORMAL' });
                }
            });

            const isMany = c => c === 'M' || c === 'N';
            const getPKs = tbl => tbl.columns.filter(col => col.keyDetail === 'PK' || col.keyDetail === 'PK_FK');

            if (connectedEntities.length >= 3) {
                // ความสัมพันธ์แบบ 3 ทางขึ้นไป (Ternary / N-ary เช่น M:M:M) -> สร้างตารางใหม่เสมอ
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

                if (isMany(c1) && isMany(c2)) {
                    // M:N หรือ M:M -> สร้างตารางใหม่ (Junction Table) โดยให้คีย์ที่ดึงมาเป็น FK
                    const relName = (relNode.text || '').trim() || (e1.table.name + '_' + e2.table.name);
                    const jTable = { name: relName, columns: [] };
                    getPKs(e1.table).forEach(pk => addOrMergeColumn(jTable, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                    getPKs(e2.table).forEach(pk => addOrMergeColumn(jTable, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                    relAttrs.forEach(a => addOrMergeColumn(jTable, a));
                    extraTables.push(jTable);
                } else if (c1 === '1' && isMany(c2)) {
                    // 1:M -> ย้าย PK ของ e1 ไปเป็น FK ที่ e2
                    getPKs(e1.table).forEach(pk => addOrMergeColumn(e2.table, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                } else if (isMany(c1) && c2 === '1') {
                    // M:1 -> ย้าย PK ของ e2 ไปเป็น FK ที่ e1
                    getPKs(e2.table).forEach(pk => addOrMergeColumn(e1.table, { name: pk.name, key: 'FK', keyDetail: 'FK' }));
                } else if (c1 === '1' && c2 === '1') {
                    // 1:1 -> ย้าย PK ของ e1 ไปเป็น FK_UNIQUE ที่ e2
                    getPKs(e1.table).forEach(pk => addOrMergeColumn(e2.table, { name: pk.name, key: 'FK', keyDetail: 'FK_UNIQUE' }));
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
        const gradedRows = [];

        answerTables.forEach(keyTable => {
            const entityName = (keyTable.name || '').trim();
            if (!entityName) return;

            const keyCols = keyTable.columns || [];
            const rowTotalCells = 1 + keyCols.length;
            totalCells += rowTotalCells;
            maxScore += rowTotalCells * unit;

            const stTable = studentMap.get(entityName.toLowerCase());

            // ถ้าผิดตั้งแต่ Entity -> ทั้งแถบไม่ได้คะแนนเลย (สีแดงทั้งหมด)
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
                gradedRows.push({ cells: cells });
                return;
            }

            // Entity ตรง -> ได้คะแนนช่อง Entity และลูปเช็ค Attribute ต่อ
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

        // แสดงแถวที่นักศึกษาวาดเกินมาจากเฉลย (ไฮไลต์สีแดงทั้งแถว)
        studentTables.forEach(st => {
            if (!st || !st.name) return;
            if (!usedStudentEntities.has(st.name.trim().toLowerCase())) {
                const cells = [{
                    text: st.name,
                    status: 'wrong',
                    note: 'Entity ไม่ตรงกับเฉลย (0 คะแนน)'
                }];
                (st.columns || []).forEach(sc => {
                    cells.push({
                        text: formatColumnDisplay(sc),
                        status: 'wrong',
                        note: '0 คะแนน'
                    });
                });
                gradedRows.push({ cells: cells });
            }
        });

        return {
            earnedScore: Number(earnedScore.toFixed(2)),
            maxScore: Number(maxScore.toFixed(2)),
            correctCells: correctCells,
            totalCells: totalCells,
            rows: gradedRows
        };
    }

    // 3. แสดงผลตารางและคะแนน
    function renderResult() {
        const thead = document.getElementById('resultTableHead');
        const tbody = document.getElementById('resultTableBody');
        const scoreNumber = document.getElementById('scoreNumber');
        const scoreSubText = document.getElementById('scoreSubText');
        const hintEl = document.getElementById('gradingRuleHint');

        if (!STUDENT_DIAGRAM) {
            scoreNumber.textContent = '0 / 0';
            scoreSubText.textContent = 'ไม่พบข้อมูลแผนภาพที่ส่งมา';
            tbody.innerHTML = '<tr><td class="text-center text-danger py-4">ไม่พบข้อมูล ER Diagram กรุณากลับไปวาดและกด Submit ใหม่</td></tr>';
            return;
        }

        const studentTables = convertDiagramToTables(STUDENT_DIAGRAM);
        const answerTables = (ANSWER_KEY_DATA && Array.isArray(ANSWER_KEY_DATA.tables)) ? ANSWER_KEY_DATA.tables : [];
        const scorePerCell = (GRADING_CRITERIA && GRADING_CRITERIA.scorePerCell) ? GRADING_CRITERIA.scorePerCell : 1;

        let rowsToRender = [];

        if (answerTables.length > 0) {
          const result = gradePerCell(answerTables, studentTables, scorePerCell);
          scoreNumber.textContent = result.earnedScore + ' / ' + result.maxScore + ' คะแนน';
          scoreSubText.textContent = 'ถูก ' + result.correctCells + ' จาก ' + result.totalCells + ' ช่อง (ช่องละ ' + scorePerCell + ' คะแนน)';
          hintEl.innerHTML = '<span class="badge bg-light text-dark border">เกณฑ์ตรวจ: เช็ค Entity ก่อน → ลูปเช็ค Attribute และชนิดคีย์ทีละช่อง</span> '
                           + '<span id="saveScoreBadge" class="badge bg-warning text-dark ms-1">กำลังบันทึกคะแนน...</span>';
          rowsToRender = result.rows;

          // ส่งข้อมูลไปบันทึกลงตาราง er_diagram_submissions
          if (QUESTION_ID) {
              const params = new URLSearchParams();
              params.append('questionId', QUESTION_ID);
              params.append('score', String(result.earnedScore));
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
                  if (!badge) return;
                  if (resData.success) {
                      badge.className = 'badge bg-success ms-1';
                      badge.textContent = 'บันทึกคะแนนลงระบบแล้ว';
                  } else {
                      badge.className = 'badge bg-danger ms-1';
                      badge.textContent = resData.message || 'บันทึกคะแนนไม่สำเร็จ';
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
            // กรณียังไม่มีเฉลยในฐานข้อมูล ให้แสดงตารางที่แปลงได้ก่อน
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

    renderResult();
})();
</script>