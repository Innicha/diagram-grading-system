<%@page import="java.sql.*"%>
<%@page import="db.DBConnection"%>
<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@taglib tagdir="/WEB-INF/tags/" prefix="mytag" %>

<mytag:ReadFile />
<mytag:header menu="3"/>
<mytag:check_login />

<%
    request.setCharacterEncoding("UTF-8");

    // รองรับชื่อพารามิเตอร์ทั้ง questionId, subjectId, id และ question_id
    String questionId = request.getParameter("questionId");
    if (questionId == null || questionId.trim().isEmpty()) {
        questionId = request.getParameter("subjectId");
    }
    if (questionId == null || questionId.trim().isEmpty()) {
        questionId = request.getParameter("id");
    }
    if (questionId == null || questionId.trim().isEmpty()) {
        questionId = request.getParameter("question_id");
    }
    if (questionId == null) questionId = "";
    String cleanQuestionId = questionId.replaceAll("[^0-9]", "");

    // ประกาศตัวแปรทั้งหมดไว้นอก if เพื่อให้ HTML ด้านล่างเรียกใช้ได้
    String dbQuestionName = "";
    String dbAnswerData = "null";
    String dbGradingCriteria = "null";
    String dbMaxScore = "0";
    String dbPdfFile = "";

    if (!cleanQuestionId.isEmpty()) {
        try (Connection con = DBConnection.getConnection()) {
            if (con != null) {
                int qIdInt = Integer.parseInt(cleanQuestionId);

                // ดึงชื่อโจทย์ คะแนน และไฟล์ PDF เดิมจากตาราง questions
                try (PreparedStatement psQ = con.prepareStatement("SELECT name, point, pdf_file FROM questions WHERE id = ?")) {
                    psQ.setInt(1, qIdInt);
                    try (ResultSet rsQ = psQ.executeQuery()) {
                        if (rsQ.next()) {
                            String qName = rsQ.getString("name");
                            if (qName != null && !qName.trim().isEmpty()) {
                                dbQuestionName = qName.trim();
                            }
                            if (rsQ.getInt("point") > 0) {
                                dbMaxScore = String.valueOf(rsQ.getInt("point"));
                            }
                            String pdf = rsQ.getString("pdf_file");
                            if (pdf != null && !pdf.trim().isEmpty()) {
                                dbPdfFile = pdf.trim();
                            }
                        }
                    }
                }

                // ดึงเฉลยเดิมและเกณฑ์คะแนนจากตาราง er_diagram_answers
                try (PreparedStatement psA = con.prepareStatement(
                        "SELECT answer_data, grading_criteria, max_score FROM er_diagram_answers WHERE question_id = ?")) {
                    psA.setInt(1, qIdInt);
                    try (ResultSet rsA = psA.executeQuery()) {
                        if (rsA.next()) {
                            String ans = rsA.getString("answer_data");
                            String crit = rsA.getString("grading_criteria");
                            String maxS = rsA.getString("max_score");

                            if (ans != null && !ans.trim().isEmpty()) {
                                dbAnswerData = ans.replace("</", "<\\/");
                            }
                            if (crit != null && !crit.trim().isEmpty()) {
                                dbGradingCriteria = crit.replace("</", "<\\/");
                            }
                            if (maxS != null && !maxS.trim().isEmpty()) {
                                dbMaxScore = maxS;
                            }
                        }
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
%>
<!DOCTYPE html>
<html lang="th">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Create Answer Key ER Diagram</title>

    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Anuphan:wght@300;400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link rel="stylesheet" href="css/bootstrap.min.css">
    <link rel="stylesheet" href="css/global.css">
    <link rel="stylesheet" href="css/AnswerKeyPages/AnswerKey_ERDiagram.css?v=10">
</head>
<body>
<div class="container-fluid answer-key-page">
    <div class="page-header d-flex align-items-center justify-content-between flex-wrap">
        <div>
            <h3><i class="bi bi-file-earmark-code-fill text-primary me-2"></i>สร้างเฉลย ER Diagram</h3>
        </div>
        <div class="d-flex align-items-center gap-2 mt-2 mt-md-0">
            <span class="question-chip" id="questionChipBadge">
                <% if (cleanQuestionId.isEmpty()) { %>
                    <i class="bi bi-plus-circle-fill me-1"></i> <strong id="questionIdLabel">สร้างโจทย์ใหม่ (สร้าง ID อัตโนมัติ)</strong>
                <% } else { %>
                    <i class="bi bi-journal-text me-1"></i> Question ID: <strong id="questionIdLabel"><%= cleanQuestionId %></strong>
                <% } %>
            </span>
        </div>
    </div>

    <div class="answer-card">
        <div class="answer-card-heading">
            <div class="heading-icon"><i class="bi bi-table"></i></div>
            <div>
                <h4>ตารางเฉลย (ขนาด 20x20)</h4>
            </div>
        </div>

        <% boolean hasExistingPdf = !dbPdfFile.isEmpty(); %>
        <div class="answer-toolbar">
            <div class="toolbar-left">
                <button type="button" class="btn btn-outline-danger" id="clearGridBtn">
                    <i class="bi bi-eraser me-1"></i>ล้างตารางทั้งหมด
                </button>
            </div>

            <div class="toolbar-center">
                <div class="toolbar-field">
                    <label for="newQuestionName">
                        <i class="bi bi-pencil-square text-primary me-1"></i>ชื่อโจทย์
                    </label>
                    <input type="text"
                        id="newQuestionName"
                        name="questionName"
                        class="question-name-input"
                        placeholder="กรอกชื่อโจทย์..."
                        value="<%= dbQuestionName.replace("\"", "&quot;") %>"
                        maxlength="100">
                </div>
            </div>

            <div class="toolbar-right">
                <div class="toolbar-field">
                    <label for="pdfFile">
                        <i class="bi bi-file-earmark-pdf-fill text-danger me-1"></i>Upload PDF
                    </label>
                    <input type="file"
                           id="pdfFile"
                           name="pdfFile"
                           class="pdf-file-input"
                           accept=".pdf,application/pdf"
                           <%= hasExistingPdf ? "" : "required" %>>
                    <span id="existingPdfContainer">
                        <% if (hasExistingPdf) {
                            String pdfUrl = dbPdfFile.startsWith("uploads/") ? dbPdfFile : ("uploads/" + dbPdfFile);
                        %>
                            <a href="<%= pdfUrl %>" target="_blank" class="pdf-existing-badge" title="<%= dbPdfFile %>">
                                <i class="bi bi-box-arrow-up-right me-1"></i><%= dbPdfFile %>
                            </a>
                        <% } %>
                    </span>
                </div>
            </div>
        </div>

        <!-- ส่วนตั้งค่าเกณฑ์การให้คะแนนแบบรายช่อง -->
        <div class="scoring-panel" id="scoringPanel">
            <div class="scoring-panel-header">
                <div class="scoring-panel-title">
                    <i class="bi bi-grid-3x3-gap-fill text-primary"></i>
                    <span>เกณฑ์การให้คะแนนแบบรายช่อง (เช็ค Entity ก่อน → ลูปเช็ค Attribute และชนิดคีย์)</span>
                </div>
                <span class="weight-status-badge is-valid" id="totalCellsBadge">รวมทั้งหมด: 0 ช่อง = 0 คะแนน</span>
            </div>

            <div class="scoring-grid">
                <div class="scoring-box is-total">
                    <label for="scorePerCellInput">คะแนนต่อ 1 ช่อง</label>
                    <div class="scoring-input-group">
                        <input type="number" id="scorePerCellInput" value="1" min="0.5" step="0.5">
                        <span class="scoring-unit">คะแนน/ช่อง</span>
                    </div>
                    <div class="scoring-sub-info text-primary">เช่น 25 ช่อง × 1 = 25 คะแนน</div>
                </div>

                <div class="scoring-box">
                    <label>จำนวนช่อง Entity</label>
                    <div class="scoring-input-group">
                        <strong class="fs-5 text-dark" id="countEntityCells">0</strong>
                        <span class="scoring-unit ms-1">ช่อง</span>
                    </div>
                    <div class="scoring-sub-info text-muted">ถ้า Entity ผิด ทั้งแถวได้ 0 คะแนน</div>
                </div>

                <div class="scoring-box">
                    <label>จำนวนช่อง Attribute</label>
                    <div class="scoring-input-group">
                        <strong class="fs-5 text-dark" id="countAttrCells">0</strong>
                        <span class="scoring-unit ms-1">ช่อง</span>
                    </div>
                    <div class="scoring-sub-info text-muted">เช็คต่อเมื่อ Entity ในแถวตรง</div>
                </div>

                <div class="scoring-box">
                    <label>ช่องที่เป็น Key (รวมอยู่ใน Attribute)</label>
                    <div class="scoring-input-group">
                        <strong class="fs-5 text-dark" id="countKeyCells">0</strong>
                        <span class="scoring-unit ms-1">ช่อง</span>
                    </div>
                    <div class="scoring-sub-info text-muted">ต้องตรงทั้งชื่อและชนิดคีย์ (PK/FK/UNIQUE)</div>
                </div>

                <div class="scoring-box">
                    <label for="totalScoreDisplay">คะแนนเต็มรวม (คำนวณอัตโนมัติ)</label>
                    <div class="scoring-input-group">
                        <input type="number" id="totalScoreDisplay" value="<%= dbMaxScore %>" readonly>
                        <span class="scoring-unit">คะแนน</span>
                    </div>
                    <div class="scoring-sub-info text-success" id="infoFormula">0 ช่อง × 1 คะแนน</div>
                </div>
            </div>
        </div>

        <div class="answer-table-wrap">
            <table class="answer-grid" id="answerGrid">
                <thead>
                    <tr>
                        <th class="table-name-heading">Entity</th>
                        <% for (int i = 1; i <= 20; i++) { %>
                            <th>C<%= i %></th>
                        <% } %>
                    </tr>
                </thead>
                <tbody id="answerGridBody"></tbody>
            </table>
        </div>

        <datalist id="keyOptions">
            <option value="(PK)"></option>
            <option value="(CK)"></option>
            <option value="(FK)"></option>
            <option value="(FK, UNIQUE)"></option>
            <option value="(PK, FK)"></option>
        </datalist>

        <div class="save-status" id="saveStatus" role="status" aria-live="polite" style="display: none;"></div>

        <div class="bottom-actions mt-3">
            <span class="bottom-hint"><i class="bi bi-database-check me-1 text-success"></i>ข้อมูลเฉลยและเกณฑ์คะแนนแบบรายช่องจะถูกบันทึกลงฐานข้อมูลโดยตรง</span>
            <button type="button" class="btn btn-primary btn-save-bottom" id="saveAnswerBtnBottom">
                <i class="bi bi-check2-circle me-1"></i>บันทึกเฉลย
            </button>
        </div>
    </div>
</div>

<script>
(() => {
    const body = document.getElementById('answerGridBody');
    const keyOptionsList = document.getElementById('keyOptions');

    const urlParams = new URLSearchParams(window.location.search);
    const rawUrlQid = urlParams.get('questionId')
               || urlParams.get('subjectId')
               || urlParams.get('id')
               || urlParams.get('question_id')
               || '';
    const serverQid = '<%= cleanQuestionId %>';

    function getActiveQuestionId() {
        const manualInput = document.getElementById('manualQuestionIdInput');
        if (manualInput) {
            return manualInput.value.replace(/[^0-9]/g, '');
        }
        return (serverQid || rawUrlQid).replace(/[^0-9]/g, '');
    }

    const initialQid = getActiveQuestionId();
    let currentQuestionId = initialQid;
    const STORAGE_KEY = 'er-answer-draft-' + (initialQid || 'new');

    const DB_ANSWER_DATA = <%= dbAnswerData %>;
    const DB_GRADING_CRITERIA = <%= dbGradingCriteria %>;
    let hasExistingPdf = <%= !dbPdfFile.isEmpty() %>;

    const MAX_ROWS = 20;
    const MAX_COLS = 20;
    const KEY_TAGS = ['(PK)', '(CK)', '(FK)', '(FK, UNIQUE)', '(PK, FK)'];

    function isKeyTagContent(content) {
        const tokens = String(content || '')
            .split(/[,/\s_]+/)
            .map(function (s) { return s.trim().toUpperCase(); })
            .filter(Boolean);
        return tokens.length > 0 && tokens.every(function (t) {
            return t === 'PK' || t === 'CK' || t === 'FK' || t === 'UNIQUE';
        });
    }

    function splitTopLevelCommas(str) {
        const parts = [];
        let current = '';
        let depth = 0;

        for (let i = 0; i < str.length; i++) {
            const ch = str[i];
            if (ch === '(') depth++;
            else if (ch === ')') depth = Math.max(0, depth - 1);

            if (ch === ',' && depth === 0) {
                if (current.trim()) parts.push(current.trim());
                current = '';
            } else {
                current += ch;
            }
        }
        if (current.trim()) parts.push(current.trim());
        return parts;
    }

    function compareAttrNames(a, b) {
        const numRegex = /^-?\d+(\.\d+)?$/;
        if (numRegex.test(a) && numRegex.test(b)) {
            return Number(a) - Number(b);
        }
        return a.localeCompare(b, undefined, { sensitivity: 'base' });
    }

    function stripKeyTags(raw) {
        const text = String(raw || '').trim();
        if (!text) return '';

        let result = '';
        let depth = 0;
        let groupStart = -1;

        for (let i = 0; i < text.length; i++) {
            const ch = text[i];
            if (ch === '(') {
                if (depth === 0) groupStart = i;
                depth++;
            } else if (ch === ')') {
                depth--;
                if (depth === 0 && groupStart !== -1) {
                    const inner = text.slice(groupStart + 1, i).trim();
                    if (!isKeyTagContent(inner)) {
                        result += text.slice(groupStart, i + 1);
                    }
                    groupStart = -1;
                }
            } else if (depth === 0) {
                result += ch;
            }
        }

        if (depth !== 0) return text;
        return result.trim();
    }

    function updateKeyDatalist(input, colIndex) {
        if (!keyOptionsList) return;
        keyOptionsList.innerHTML = '';

        if (colIndex < 1) return;

        const raw = input.value.trim();
        if (!raw) {
            KEY_TAGS.forEach(function (tag) {
                const opt = document.createElement('option');
                opt.value = tag;
                keyOptionsList.appendChild(opt);
            });
            return;
        }

        const parsed = parseCellValue(raw);
        const cleanBase = stripKeyTags(raw);

        if (!cleanBase || parsed.isComposite || cleanBase.indexOf('(') !== -1) {
            return;
        }

        input.dataset.lastBase = cleanBase;

        KEY_TAGS.forEach(function (suffix) {
            const opt = document.createElement('option');
            opt.value = cleanBase + suffix;
            keyOptionsList.appendChild(opt);
        });
    }

    function parseCellValue(raw) {
        const text = String(raw || '').trim();
        if (!text) {
            return {
                raw: '',
                name: '',
                key: 'NORMAL',
                keyDetail: 'NORMAL',
                isUnique: false,
                isComposite: false,
                subColumns: []
            };
        }

        const groups = [];
        let baseName = '';
        let depth = 0;
        let groupStart = -1;

        for (let i = 0; i < text.length; i++) {
            const ch = text[i];
            if (ch === '(') {
                if (depth === 0) groupStart = i + 1;
                depth++;
            } else if (ch === ')') {
                depth--;
                if (depth === 0 && groupStart !== -1) {
                    groups.push(text.slice(groupStart, i).trim());
                    groupStart = -1;
                }
            } else if (depth === 0) {
                baseName += ch;
            }
        }

        if (depth !== 0) {
            return {
                raw: text,
                name: text,
                key: 'NORMAL',
                keyDetail: 'NORMAL',
                isUnique: false,
                isComposite: false,
                subColumns: []
            };
        }

        baseName = baseName.trim();
        let hasPK = false;
        let hasCK = false;
        let hasFK = false;
        let hasUnique = false;
        const subColumns = [];
        const seenNames = new Set();

        groups.forEach(function (group) {
            if (isKeyTagContent(group)) {
                if (/\bPK\b/i.test(group)) hasPK = true;
                if (/\bCK\b/i.test(group)) hasCK = true;
                if (/\bFK\b/i.test(group)) hasFK = true;
                if (/\bUNIQUE\b/i.test(group)) hasUnique = true;
            } else {
                splitTopLevelCommas(group).forEach(function (item) {
                    const sub = parseCellValue(item);
                    const lower = sub.name.toLowerCase();
                    if (!sub.name || seenNames.has(lower)) return;
                    seenNames.add(lower);

                    subColumns.push({
                        name: sub.name,
                        key: sub.key,
                        keyDetail: sub.keyDetail,
                        attribute_type:
                            sub.key === 'PK' ? 'primaryKey'
                            : sub.key === 'FK' ? 'foreignKey'
                            : 'attribute'
                    });
                });
            }
        });

        subColumns.sort(function (a, b) {
            return compareAttrNames(a.name, b.name);
        });

        let keyDetail = 'NORMAL';
        if (hasPK && hasFK) keyDetail = 'PK_FK';
        else if (hasPK) keyDetail = 'PK';
        else if (hasCK) keyDetail = 'CK';
        else if (hasFK && hasUnique) keyDetail = 'FK_UNIQUE';
        else if (hasFK) keyDetail = 'FK';

        const key = keyDetail === 'FK_UNIQUE' ? 'FK' : keyDetail;

        return {
            raw: text,
            name: baseName,
            key: key,
            keyDetail: keyDetail,
            isUnique: hasUnique,
            isComposite: subColumns.length > 0,
            subColumns: subColumns
        };
    }

    function applyCellState(td, input, colIndex) {
        td.classList.remove('cell-pk', 'cell-fk', 'cell-fk-unique', 'cell-pk-fk', 'cell-composite');
        if (colIndex === 0) return;

        const parsed = parseCellValue(input.value);
        if (!input.value.trim()) return;

        if (parsed.isComposite) {
            td.classList.add('cell-composite');
        } else if (parsed.keyDetail === 'PK_FK') {
            td.classList.add('cell-pk-fk');
        } else if (parsed.keyDetail === 'PK') {
            td.classList.add('cell-pk');
        } else if (parsed.keyDetail === 'CK') { 
            td.classList.add('cell-ck');
        } else if (parsed.keyDetail === 'FK_UNIQUE') {
            td.classList.add('cell-fk-unique');
        } else if (parsed.keyDetail === 'FK') {
            td.classList.add('cell-fk');
        }
    }

    function makeCell(value, label, extraClass, colIndex) {
        const td = document.createElement('td');
        if (extraClass) td.className = extraClass;

        const input = document.createElement('input');
        input.type = 'text';
        input.value = value || '';
        input.autocomplete = 'off';
        input.setAttribute('aria-label', label);

        if (colIndex >= 1) {
            input.setAttribute('list', 'keyOptions');
        }

        input.addEventListener('focus', function () {
            updateKeyDatalist(input, colIndex);
        });

        input.addEventListener('input', function () {
            const trimmed = input.value.trim();
            if (KEY_TAGS.includes(trimmed) && input.dataset.lastBase) {
                input.value = input.dataset.lastBase + trimmed;
            }
            updateKeyDatalist(input, colIndex);
            applyCellState(td, input, colIndex);
            updateScoringSummary();
        });

        applyCellState(td, input, colIndex);
        td.appendChild(input);
        return td;
    }

    function addRow(values) {
        const rowValues = Array.isArray(values) ? values : [];
        const tr = document.createElement('tr');
        tr.appendChild(makeCell(rowValues[0] || '', 'ชื่อตาราง', 'table-name-cell', 0));

        for (let i = 1; i <= MAX_COLS; i++) {
            tr.appendChild(makeCell(rowValues[i] || '', 'C' + i, '', i));
        }

        body.appendChild(tr);
    }

    function addRows(count) {
        for (let i = 0; i < count; i++) addRow();
    }

    function formatLineFromColumns(name, columns) {
        const pkCols = [];
        const otherCols = [];

        columns.forEach(function (col) {
            if (!col.name) return;
            if (col.key === 'PK') {
                pkCols.push(col.name + '(PK)');
            } else if (col.key === 'PK_FK') {
                pkCols.push(col.name + '(PK)(FK)');
            } else if (col.key === 'CK') { 
                otherCols.push(col.name + '(CK)');
            } else if (col.key === 'FK') {
                otherCols.push(col.name + '(FK)');
            } else {
                otherCols.push(col.name);
            }
        });

        return [name].concat(pkCols, otherCols).join(',');
    }

    function inferRelationships(tables) {
        const relationships = [];
        const relationshipLines = [];

        const tableMeta = tables.map(function (t, idx) {
            const pkParts = [];
            const fkCols = [];

            (t.columns || []).forEach(function (col) {
                if (col.key === 'PK' || col.key === 'PK_FK') {
                    splitTopLevelCommas(col.name).forEach(function (part) {
                        if (part) pkParts.push(part);
                    });
                }
                if (col.key === 'FK' || col.key === 'PK_FK') {
                    fkCols.push(col);
                }
            });

            return {
                rowIndex: idx,
                name: t.name,
                columns: t.columns || [],
                pkParts: pkParts,
                fkCols: fkCols
            };
        });

        const pkOwnerMap = {};
        tableMeta.forEach(function (tm) {
            if (tm.pkParts.length === 1) {
                const pkCol = tm.columns.find(function (col) {
                    return col.key === 'PK' || col.key === 'PK_FK';
                });
                const isPurePk = pkCol && pkCol.keyDetail === 'PK';
                const keyLower = tm.pkParts[0].toLowerCase();
                if (isPurePk && !pkOwnerMap[keyLower]) {
                    pkOwnerMap[keyLower] = tm;
                }
            }
        });
        tableMeta.forEach(function (tm) {
            if (tm.pkParts.length === 1) {
                const keyLower = tm.pkParts[0].toLowerCase();
                if (!pkOwnerMap[keyLower]) {
                    pkOwnerMap[keyLower] = tm;
                }
            }
        });

        const junctionTables = new Set();

        tableMeta.forEach(function (tm) {
            const referencedOwners = [];
            const seenOwner = new Set();

            if (tm.pkParts.length >= 2) {
                tm.pkParts.forEach(function (pkName) {
                    const owner = pkOwnerMap[pkName.toLowerCase()];
                    if (owner && owner.name !== tm.name && !seenOwner.has(owner.name)) {
                        seenOwner.add(owner.name);
                        referencedOwners.push(owner);
                    }
                });
            } else if (tm.pkParts.length === 1 && tm.fkCols.length >= 1) {
                const pkOwner = pkOwnerMap[tm.pkParts[0].toLowerCase()];
                if (pkOwner && pkOwner.name !== tm.name) {
                    seenOwner.add(pkOwner.name);
                    referencedOwners.push(pkOwner);

                    tm.fkCols.forEach(function (fkCol) {
                        const fkOwner = pkOwnerMap[fkCol.name.toLowerCase()];
                        if (fkOwner && fkOwner.name !== tm.name && !seenOwner.has(fkOwner.name)) {
                            seenOwner.add(fkOwner.name);
                            referencedOwners.push(fkOwner);
                        }
                    });
                }
            }

            if (referencedOwners.length >= 2) {
                junctionTables.add(tm.name);
                referencedOwners.sort(function (a, b) { return a.rowIndex - b.rowIndex; });

                for (let i = 0; i < referencedOwners.length; i++) {
                    for (let j = i + 1; j < referencedOwners.length; j++) {
                        const e1 = referencedOwners[i];
                        const e2 = referencedOwners[j];

                        relationships.push({
                            name: tm.name,
                            relation_type: 'M:N',
                            endpoints: [
                                { entity: e1.name, cardinality: 'M' },
                                { entity: e2.name, cardinality: 'N' }
                            ]
                        });
                        relationshipLines.push(e1.name + ',M,' + tm.name + ',N,' + e2.name);
                    }
                }
            }
        });

        const fkLinks = [];
        tableMeta.forEach(function (tm) {
            if (junctionTables.has(tm.name)) return;

            tm.fkCols.forEach(function (fkCol) {
                const parent = pkOwnerMap[fkCol.name.toLowerCase()];
                if (!parent) return;

                fkLinks.push({
                    child: tm,
                    parent: parent,
                    colName: fkCol.name,
                    isUnique: Boolean(fkCol.is_unique),
                    used: false
                });
            });
        });

        for (let i = 0; i < fkLinks.length; i++) {
            const a = fkLinks[i];
            if (a.used || a.isUnique || a.child.name === a.parent.name) continue;

            for (let j = i + 1; j < fkLinks.length; j++) {
                const b = fkLinks[j];
                if (b.used || b.isUnique) continue;

                if (a.child.name === b.parent.name && a.parent.name === b.child.name) {
                    a.used = true;
                    b.used = true;

                    const first = a.child.rowIndex <= a.parent.rowIndex ? a.child : a.parent;
                    const second = first === a.child ? a.parent : a.child;

                    relationships.push({
                        name: '',
                        relation_type: 'M:N',
                        endpoints: [
                            { entity: first.name, cardinality: 'M' },
                            { entity: second.name, cardinality: 'N' }
                        ]
                    });
                    relationshipLines.push(first.name + ',M,,N,' + second.name);
                    break;
                }
            }
        }

        fkLinks.forEach(function (link) {
            if (link.used) return;

            if (link.isUnique) {
                const first = link.parent.rowIndex <= link.child.rowIndex ? link.parent : link.child;
                const second = first === link.parent ? link.child : link.parent;

                relationships.push({
                    name: '',
                    relation_type: '1:1',
                    via_key: link.colName,
                    endpoints: [
                        { entity: first.name, cardinality: '1' },
                        { entity: second.name, cardinality: '1' }
                    ]
                });
                relationshipLines.push(first.name + ',1,,1,' + second.name);
            } else {
                if (link.parent.rowIndex <= link.child.rowIndex) {
                    relationships.push({
                        name: '',
                        relation_type: '1:M',
                        via_key: link.colName,
                        endpoints: [
                            { entity: link.parent.name, cardinality: '1' },
                            { entity: link.child.name, cardinality: 'M' }
                        ]
                    });
                    relationshipLines.push(link.parent.name + ',1,,M,' + link.child.name);
                } else {
                    relationships.push({
                        name: '',
                        relation_type: 'M:1',
                        via_key: link.colName,
                        endpoints: [
                            { entity: link.child.name, cardinality: 'M' },
                            { entity: link.parent.name, cardinality: '1' }
                        ]
                    });
                    relationshipLines.push(link.child.name + ',M,,1,' + link.parent.name);
                }
            }
        });

        return {
            relationships: relationships,
            relationshipLines: relationshipLines
        };
    }

    // นับจำนวนช่องทั้งหมดแบบรายช่อง (Entity + Attribute ในแถวที่มี Entity)
    function countGridCells(data) {
        let entityCells = 0;
        let attrCells = 0;
        let keyCells = 0;

        (data.tables || []).forEach(function (t) {
            if (!t.name || !t.name.trim()) return;
            entityCells += 1;

            (t.columns || []).forEach(function (col) {
                attrCells += 1;
                if (col.keyDetail && col.keyDetail !== 'NORMAL') {
                    keyCells += 1;
                }
            });
        });

        return {
            entityCells: entityCells,
            attrCells: attrCells,
            keyCells: keyCells,
            totalCells: entityCells + attrCells
        };
    }

    function getScoringConfig(data) {
        const scorePerCell = Math.max(0.5, parseFloat(document.getElementById('scorePerCellInput')?.value) || 1);
        const answerData = data || collectData();
        const stats = countGridCells(answerData);
        const totalScore = Number((stats.totalCells * scorePerCell).toFixed(2));

        return {
            mode: 'PER_CELL',
            gradingOrder: 'ENTITY_FIRST_THEN_ATTRIBUTES_AND_KEY',
            failRowIfEntityWrong: true,
            checkKeyType: true,
            scorePerCell: scorePerCell,
            entityCells: stats.entityCells,
            attributeCells: stats.attrCells,
            keyCells: stats.keyCells,
            totalCells: stats.totalCells,
            totalScore: totalScore
        };
    }

    function updateScoringSummary() {
        const data = collectData();
        const cfg = getScoringConfig(data);

        const countEntityEl = document.getElementById('countEntityCells');
        const countAttrEl = document.getElementById('countAttrCells');
        const countKeyEl = document.getElementById('countKeyCells');
        const totalScoreEl = document.getElementById('totalScoreDisplay');
        const totalBadgeEl = document.getElementById('totalCellsBadge');
        const infoFormulaEl = document.getElementById('infoFormula');

        if (countEntityEl) countEntityEl.textContent = cfg.entityCells;
        if (countAttrEl) countAttrEl.textContent = cfg.attributeCells;
        if (countKeyEl) countKeyEl.textContent = cfg.keyCells;
        if (totalScoreEl) totalScoreEl.value = cfg.totalScore;
        if (totalBadgeEl) {
            totalBadgeEl.textContent = 'รวมทั้งหมด: ' + cfg.totalCells + ' ช่อง = ' + cfg.totalScore + ' คะแนน';
            totalBadgeEl.className = 'weight-status-badge ' + (cfg.totalCells > 0 ? 'is-valid' : 'is-invalid');
        }
        if (infoFormulaEl) {
            infoFormulaEl.textContent = cfg.totalCells + ' ช่อง × ' + cfg.scorePerCell + ' คะแนน';
        }
    }

    function collectData() {
        const currentQid = getActiveQuestionId();
        const rows = [];
        const tables = [];
        const compositeAttributes = [];
        const entityLines = [];
        const compositeLines = [];

        [...body.querySelectorAll('tr')].forEach(function (tr, index) {
            const values = [...tr.querySelectorAll('input')].map(function (input) { return input.value.trim(); });

            if (values.some(function (value) { return value !== ''; })) {
                const tableName = values[0];
                const rawColumns = [];
                const normalizedColumns = [];

                values.slice(1).forEach(function (value, i) {
                    if (value === '') return;

                    const parsed = parseCellValue(value);

                    rawColumns.push({
                        column: 'C' + (i + 1),
                        value: value,
                        name: parsed.name,
                        keyType: parsed.keyDetail,
                        isUnique: parsed.isUnique,
                        isComposite: parsed.isComposite,
                        subColumns: parsed.subColumns
                    });

                    normalizedColumns.push({
                        name: parsed.name,
                        key: parsed.key,
                        keyDetail: parsed.keyDetail,
                        is_unique: parsed.isUnique,
                        attribute_type: parsed.isComposite
                            ? 'compositeAttribute'
                            : parsed.key === 'PK' ? 'primaryKey'
                            : parsed.key === 'CK' ? 'candidateKey'
                            : parsed.key === 'FK' ? 'foreignKey'
                            : parsed.key === 'PK_FK' ? 'primaryKey'
                            : 'attribute'
                    });

                    if (parsed.isComposite) {
                        const compObj = {
                            name: parsed.name,
                            entity_type: 'compositeAttribute',
                            parent_entity: tableName,
                            columns: parsed.subColumns
                        };
                        compositeAttributes.push(compObj);
                        compositeLines.push(formatLineFromColumns(compObj.name, compObj.columns));
                    }
                });

                rows.push({
                    row: index + 1,
                    tableName: tableName,
                    columns: rawColumns
                });

                if (tableName !== '') {
                    tables.push({
                        name: tableName,
                        columns: normalizedColumns
                    });
                    entityLines.push(formatLineFromColumns(tableName, normalizedColumns));
                }
            }
        });

        const inferred = inferRelationships(tables);

        return {
            version: 2,
            format: 'ER_ANSWER_TABLE',
            questionId: currentQid,
            columnCount: MAX_COLS,
            rows: rows,
            tables: tables,
            composite_attributes: compositeAttributes,
            relationships: inferred.relationships,
            formatted_text: {
                entities: entityLines,
                composite_attributes: compositeLines,
                relationships: inferred.relationshipLines
            }
        };
    }

    function showStatus(message, success) {
        const status = document.getElementById('saveStatus');
        if (!status) return;
        status.textContent = message;
        status.className = 'save-status ' + (success ? 'success' : 'error') + ' mt-3 p-2 rounded';
        status.style.display = 'block';

        setTimeout(function () {
            status.style.display = 'none';
        }, 4000);
    }

    function applyScoringToForm(scoring) {
        const scorePerCellInput = document.getElementById('scorePerCellInput');
        if (!scorePerCellInput) return;

        if (scoring && scoring.mode === 'PER_CELL' && scoring.scorePerCell != null) {
            scorePerCellInput.value = scoring.scorePerCell;
        } else {
            scorePerCellInput.value = 1;
        }
    }

    function renderRowsFromData(data) {
        if (!data || !Array.isArray(data.rows)) return false;

        body.innerHTML = '';
        data.rows.forEach(function (row) {
            const values = Array(MAX_COLS + 1).fill('');
            values[0] = row.tableName || '';

            (row.columns || []).forEach(function (col) {
                const idx = parseInt(String(col.column || '').replace('C', ''), 10);
                if (idx >= 1 && idx <= MAX_COLS) {
                    values[idx] = col.value || '';
                }
            });
            addRow(values);
        });

        const currentRows = body.querySelectorAll('tr').length;
        if (currentRows < MAX_ROWS) {
            addRows(MAX_ROWS - currentRows);
        } else if (currentRows > MAX_ROWS) {
            const allRows = body.querySelectorAll('tr');
            for (let i = MAX_ROWS; i < allRows.length; i++) allRows[i].remove();
        }
        return true;
    }

    // ฟังก์ชันช่วยตรวจคำตอบแบบรายช่อง (Entity ก่อน -> ลูป Attribute -> เช็คชนิด Key)
    // ส่งออกไว้ที่ window.gradeErDiagramPerCell เผื่อหน้าอื่นเรียกใช้ได้ทันที
    window.gradeErDiagramPerCell = function (answerKeyTables, studentTables, scorePerCell) {
        const unit = Math.max(0.5, parseFloat(scorePerCell) || 1);
        const studentMap = new Map();

        (studentTables || []).forEach(function (st) {
            if (!st || !st.name) return;
            studentMap.set(String(st.name).trim().toLowerCase(), st);
        });

        let earnedScore = 0;
        let maxScore = 0;
        const details = [];

        (answerKeyTables || []).forEach(function (keyTable) {
            const entityName = String(keyTable.name || '').trim();
            if (!entityName) return;

            const keyCols = keyTable.columns || [];
            const rowCells = 1 + keyCols.length;
            const rowMax = rowCells * unit;
            maxScore += rowMax;

            const stTable = studentMap.get(entityName.toLowerCase());
            if (!stTable) {
                // ผิดตั้งแต่ Entity -> ทั้งแถบได้ 0 คะแนน
                details.push({
                    entity: entityName,
                    entityMatched: false,
                    rowScore: 0,
                    rowMax: rowMax,
                    cells: []
                });
                return;
            }

            // Entity ตรง ได้คะแนนช่อง Entity
            let rowScore = unit;
            const stAttrMap = new Map();
            (stTable.columns || []).forEach(function (sc) {
                if (!sc || !sc.name) return;
                stAttrMap.set(String(sc.name).trim().toLowerCase(), sc);
            });

            const cellResults = [{
                type: 'ENTITY',
                name: entityName,
                correct: true,
                score: unit
            }];

            // ลูปเช็ค Attribute และชนิดคีย์ทีละช่อง
            keyCols.forEach(function (kc) {
                const attrName = String(kc.name || '').trim();
                const expectedKey = String(kc.keyDetail || kc.key || 'NORMAL').toUpperCase();
                const stAttr = stAttrMap.get(attrName.toLowerCase());

                if (!stAttr) {
                    cellResults.push({
                        type: 'ATTRIBUTE',
                        name: attrName,
                        expectedKey: expectedKey,
                        studentKey: null,
                        correct: false,
                        score: 0
                    });
                    return;
                }

                const studentKey = String(stAttr.keyDetail || stAttr.key || 'NORMAL').toUpperCase();
                const isKeyCorrect = expectedKey === 'NORMAL'
                    ? (studentKey === 'NORMAL')
                    : (studentKey === expectedKey);

                if (isKeyCorrect) {
                    rowScore += unit;
                    cellResults.push({
                        type: 'ATTRIBUTE',
                        name: attrName,
                        expectedKey: expectedKey,
                        studentKey: studentKey,
                        correct: true,
                        score: unit
                    });
                } else {
                    cellResults.push({
                        type: 'ATTRIBUTE',
                        name: attrName,
                        expectedKey: expectedKey,
                        studentKey: studentKey,
                        correct: false,
                        score: 0
                    });
                }
            });

            earnedScore += rowScore;
            details.push({
                entity: entityName,
                entityMatched: true,
                rowScore: rowScore,
                rowMax: rowMax,
                cells: cellResults
            });
        });

        return {
            earnedScore: Number(earnedScore.toFixed(2)),
            maxScore: Number(maxScore.toFixed(2)),
            details: details
        };
    };

    async function saveToDatabase() {
        const nameInput = document.getElementById('newQuestionName');
        const secInput = document.getElementById('newQuestionSec');

        if (!currentQuestionId && nameInput && !nameInput.value.trim()) {
            showStatus('กรุณากรอกชื่อโจทย์ก่อนบันทึก', false);
            nameInput.focus();
            return;
        }

        const pdfInput = document.getElementById('pdfFile');
        const hasNewFile = pdfInput && pdfInput.files && pdfInput.files.length > 0;
        if (!hasExistingPdf && !hasNewFile) {
            showStatus('กรุณาอัปโหลดไฟล์โจทย์ (PDF) ก่อนบันทึก', false);
            if (pdfInput) pdfInput.focus();
            return;
        }

        const answerData = collectData();
        if (!answerData.tables || answerData.tables.length === 0) {
            showStatus('กรุณากรอกข้อมูลเฉลยอย่างน้อย 1 Entity ก่อนบันทึก', false);
            return;
        }

        const cfg = getScoringConfig(answerData);
        if (cfg.totalCells <= 0) {
            showStatus('ไม่พบช่องเฉลยสำหรับคำนวณคะแนน', false);
            return;
        }

        const saveBtn = document.getElementById('saveAnswerBtnBottom');
        if (saveBtn) saveBtn.disabled = true;

        try {
            const formData = new FormData();
            if (currentQuestionId) {
                formData.append('questionId', currentQuestionId);
            }
            if (nameInput) {
                formData.append('questionName', nameInput.value.trim());
            }
            if (secInput) {
                formData.append('questionSec', secInput.value.trim());
            }
            formData.append('answerData', JSON.stringify(answerData));
            formData.append('gradingCriteria', JSON.stringify(cfg));
            formData.append('maxScore', String(cfg.totalScore));

            if (hasNewFile) {
                formData.append('pdfFile', pdfInput.files[0]);
            }

            const targetUrl = currentQuestionId
                ? 'SaveAnswerKey_ERDiagram.jsp?questionId=' + encodeURIComponent(currentQuestionId)
                : 'SaveAnswerKey_ERDiagram.jsp';

            const response = await fetch(targetUrl, {
                method: 'POST',
                body: formData
            });

            const rawText = await response.text();
            let result;
            try {
                result = JSON.parse(rawText);
            } catch (parseErr) {
                console.error('Server returned non-JSON (HTTP ' + response.status + '):', rawText);
                showStatus('เซิร์ฟเวอร์เกิดข้อผิดพลาด (' + response.status + ') กรุณาดูรายละเอียดใน Console', false);
                return;
            }

            if (response.ok && result.success) {
                if (result.questionId) {
                    currentQuestionId = String(result.questionId);
                    const chipBadge = document.getElementById('questionChipBadge');
                    if (chipBadge) {
                        chipBadge.innerHTML = '<i class="bi bi-journal-text me-1"></i> Question ID: <strong>' + currentQuestionId + '</strong>';
                    }
                    const newPanel = document.getElementById('newQuestionPanel');
                    if (newPanel) newPanel.style.display = 'none';

                    const newUrl = new URL(window.location.href);
                    newUrl.searchParams.set('questionId', currentQuestionId);
                    window.history.replaceState({}, '', newUrl.toString());
                    localStorage.removeItem('er-answer-draft-new');
                }

                localStorage.setItem('er-answer-draft-' + currentQuestionId, JSON.stringify({
                    ...answerData,
                    scoring: cfg
                }));

                if (result.pdfFile) {
                    hasExistingPdf = true;
                    const badgeContainer = document.getElementById('existingPdfContainer');
                    if (badgeContainer) {
                        badgeContainer.innerHTML =
                            '<a href="uploads/' + result.pdfFile + '" target="_blank" class="pdf-existing-badge" title="' + result.pdfFile + '">' +
                            '<i class="bi bi-box-arrow-up-right me-1"></i>' + result.pdfFile + '</a>';
                    }
                    if (pdfInput) pdfInput.required = false;
                }

                showStatus(result.message || 'บันทึกเฉลยและเกณฑ์คะแนนแบบรายช่องลงฐานข้อมูลเรียบร้อยแล้ว', true);
            } else {
                showStatus(result.message || 'บันทึกเฉลยไม่สำเร็จ', false);
            }
        } catch (err) {
            console.error('Save DB Error:', err);
            showStatus('เกิดข้อผิดพลาดในการเชื่อมต่อเซิร์ฟเวอร์', false);
        } finally {
            if (saveBtn) saveBtn.disabled = false;
        }
    }

    function loadInitialData() {
        if (DB_ANSWER_DATA && Array.isArray(DB_ANSWER_DATA.rows)) {
            renderRowsFromData(DB_ANSWER_DATA);
            applyScoringToForm(DB_GRADING_CRITERIA);
            updateScoringSummary();
            showStatus('โหลดข้อมูลเฉลยจากฐานข้อมูลเรียบร้อยแล้ว', true);
            return;
        }

        try {
            const raw = localStorage.getItem(STORAGE_KEY);
            if (raw) {
                const draft = JSON.parse(raw);
                if (renderRowsFromData(draft)) {
                    applyScoringToForm(draft.scoring || DB_GRADING_CRITERIA);
                    updateScoringSummary();
                    showStatus('กู้คืนฉบับร่างที่บันทึกไว้ในเบราว์เซอร์แล้ว', true);
                    return;
                }
            }
        } catch (e) {
            console.error('โหลดฉบับร่างไม่สำเร็จ:', e);
        }

        addRows(MAX_ROWS);
        applyScoringToForm(DB_GRADING_CRITERIA);
        updateScoringSummary();
    }

    const clearGridBtn = document.getElementById('clearGridBtn');
    if (clearGridBtn) {
        clearGridBtn.addEventListener('click', function () {
            if (confirm('ต้องการล้างข้อมูลในตารางทั้งหมดหรือไม่?')) {
                body.innerHTML = '';
                addRows(MAX_ROWS);
                localStorage.removeItem(STORAGE_KEY);
                updateScoringSummary();
            }
        });
    }

    const saveAnswerBtnBottom = document.getElementById('saveAnswerBtnBottom');
    if (saveAnswerBtnBottom) {
        saveAnswerBtnBottom.addEventListener('click', saveToDatabase);
    }

    const scorePerCellInput = document.getElementById('scorePerCellInput');
    if (scorePerCellInput) {
        scorePerCellInput.addEventListener('input', updateScoringSummary);
        scorePerCellInput.addEventListener('change', updateScoringSummary);
    }

    loadInitialData();
})();
</script>
</body>
</html>