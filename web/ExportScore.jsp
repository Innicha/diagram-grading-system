<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="db.DBConnection"%>
<%@page contentType="application/vnd.ms-excel; charset=UTF-8" pageEncoding="UTF-8"%>
<%!
    private String escapeHtml(String value) {
        if (value == null) return "";
        return value.replace("&", "&amp;")
                    .replace("<", "&lt;")
                    .replace(">", "&gt;")
                    .replace("\"", "&quot;")
                    .replace("'", "&#39;");
    }
%>
<%
    request.setCharacterEncoding("UTF-8");

    String exportSection = request.getParameter("exportSection");
    boolean isAll = (exportSection == null || exportSection.trim().isEmpty() || "all".equalsIgnoreCase(exportSection.trim()));
    if (!isAll) {
        exportSection = exportSection.trim();
    }

    String fileName = isAll
            ? "student_scores_all.xls"
            : "student_scores_sec_" + exportSection.replaceAll("[^a-zA-Z0-9_-]", "") + ".xls";

    Connection con = null;
    List questionsList = new ArrayList();
    Map erScores = new HashMap();
    Map algoScores = new HashMap();
    List studentsList = new ArrayList();

    try {
        con = DBConnection.getConnection();

        // 1. ดึงรายชื่อโจทย์ทุกโจทย์
        PreparedStatement qPs = null;
        ResultSet qRs = null;
        try {
            String qSql = "SELECT id, name, point, question_type FROM questions ORDER BY id ASC";
            qPs = con.prepareStatement(qSql);
            qRs = qPs.executeQuery();
            while (qRs.next()) {
                Map qMap = new HashMap();
                qMap.put("id", Integer.valueOf(qRs.getInt("id")));
                qMap.put("name", qRs.getString("name"));
                qMap.put("point", Integer.valueOf(qRs.getInt("point")));
                qMap.put("question_type", qRs.getString("question_type"));
                questionsList.add(qMap);
            }
        } finally {
            if (qRs != null) try { qRs.close(); } catch (Exception e) {}
            if (qPs != null) try { qPs.close(); } catch (Exception e) {}
        }

        // 2. โหลดคะแนน ER Diagram
        PreparedStatement erPs = null;
        ResultSet erRs = null;
        try {
            erPs = con.prepareStatement("SELECT student_id, question_id, score FROM er_diagram_submissions");
            erRs = erPs.executeQuery();
            while (erRs.next()) {
                if (erRs.getObject("score") != null) {
                    erScores.put(erRs.getInt("student_id") + "_" + erRs.getInt("question_id"), Integer.valueOf(erRs.getInt("score")));
                }
            }
        } catch (Exception e) {
        } finally {
            if (erRs != null) try { erRs.close(); } catch (Exception e) {}
            if (erPs != null) try { erPs.close(); } catch (Exception e) {}
        }

        // 3. โหลดคะแนน Algorithm
        PreparedStatement algoPs = null;
        ResultSet algoRs = null;
        try {
            algoPs = con.prepareStatement("SELECT student_id, question_id, score FROM algorithm_submissions");
            algoRs = algoPs.executeQuery();
            while (algoRs.next()) {
                if (algoRs.getObject("score") != null) {
                    algoScores.put(algoRs.getInt("student_id") + "_" + algoRs.getInt("question_id"), Integer.valueOf(algoRs.getInt("score")));
                }
            }
        } catch (Exception e) {
        } finally {
            if (algoRs != null) try { algoRs.close(); } catch (Exception e) {}
            if (algoPs != null) try { algoPs.close(); } catch (Exception e) {}
        }

        // 4. ดึงรายชื่อนักศึกษา
        PreparedStatement sPs = null;
        ResultSet sRs = null;
        try {
            if (isAll) {
                sPs = con.prepareStatement("SELECT id, sec, username, full_name FROM users WHERE role = 'student' ORDER BY sec ASC, username ASC");
            } else {
                sPs = con.prepareStatement("SELECT id, sec, username, full_name FROM users WHERE role = 'student' AND sec = ? ORDER BY username ASC");
                sPs.setString(1, exportSection);
            }
            sRs = sPs.executeQuery();
            while (sRs.next()) {
                Map sMap = new HashMap();
                sMap.put("id", Integer.valueOf(sRs.getInt("id")));
                sMap.put("sec", sRs.getString("sec"));
                sMap.put("username", sRs.getString("username"));
                sMap.put("full_name", sRs.getString("full_name"));
                studentsList.add(sMap);
            }
        } finally {
            if (sRs != null) try { sRs.close(); } catch (Exception e) {}
            if (sPs != null) try { sPs.close(); } catch (Exception e) {}
        }

        // ตั้ง Header ดาวน์โหลดเมื่อดึงข้อมูลสำเร็จแล้ว
        response.setHeader("Content-Disposition", "attachment; filename=\"" + fileName + "\"");

    } catch (Exception e) {
        response.setContentType("text/plain; charset=UTF-8");
        out.println("Export Error: " + e.toString());
        e.printStackTrace(new java.io.PrintWriter(out));
        return;
    } finally {
        if (con != null) try { con.close(); } catch (Exception e) {}
    }
%>
<!DOCTYPE html>
<html xmlns:o="urn:schemas-microsoft-com:office:office"
      xmlns:x="urn:schemas-microsoft-com:office:excel"
      xmlns="http://www.w3.org/TR/REC-html40">
<head>
    <meta http-equiv="Content-Type" content="text/html; charset=UTF-8">
    <style>
        body { font-family: "Sarabun", "TH SarabunPSK", Arial, sans-serif; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #000000; padding: 6px 10px; vertical-align: middle; }
        th { background-color: #D9E1F2; font-weight: bold; text-align: center; }
        .text-center { text-align: center; }
        .text-left { text-align: left; }
        .text-format { mso-number-format: "\@"; }
    </style>
</head>
<body>
    <table>
        <thead>
            <tr>
                <% if (isAll) { %>
                    <th>เซคชัน</th>
                <% } %>
                <th>รหัสนักศึกษา</th>
                <th>ชื่อ-นามสกุล</th>
                <% for (int i = 0; i < questionsList.size(); i++) {
                    Map q = (Map) questionsList.get(i);
                %>
                    <th>
                        <%= escapeHtml((String) q.get("name")) %><br>
                        (<%= q.get("point") %> คะแนน)
                    </th>
                <% } %>
            </tr>
        </thead>
        <tbody>
            <% for (int i = 0; i < studentsList.size(); i++) {
                Map s = (Map) studentsList.get(i);
                int studentDbId = ((Integer) s.get("id")).intValue();
                String secVal = (String) s.get("sec");
                String username = (String) s.get("username");
                String fullName = (String) s.get("full_name");
            %>
                <tr>
                    <% if (isAll) { %>
                        <td class="text-center"><%= secVal != null ? "Sec " + escapeHtml(secVal) : "-" %></td>
                    <% } %>
                    <td class="text-center text-format"><%= escapeHtml(username) %></td>
                    <td class="text-left"><%= escapeHtml(fullName) %></td>
                    <% for (int j = 0; j < questionsList.size(); j++) {
                        Map q = (Map) questionsList.get(j);
                        int qId = ((Integer) q.get("id")).intValue();
                        String qType = (String) q.get("question_type");
                        String key = studentDbId + "_" + qId;
                        Integer sc = "ER_DIAGRAM".equals(qType) ? (Integer) erScores.get(key) : (Integer) algoScores.get(key);
                    %>
                        <td class="text-center"><%= sc != null ? sc : "-" %></td>
                    <% } %>
                </tr>
            <% } %>
        </tbody>
    </table>
</body>
</html>