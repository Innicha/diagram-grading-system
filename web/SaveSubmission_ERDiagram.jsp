<%@page import="java.sql.*"%>
<%@page import="java.math.BigDecimal"%>
<%@page import="java.math.RoundingMode"%>
<%@page import="db.DBConnection"%>
<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    request.setCharacterEncoding("UTF-8");
    response.setContentType("application/json; charset=UTF-8");

    // 1. ดึง student_id จาก Session
    Object userIdObj = session.getAttribute("UserId");
    if (userIdObj == null) userIdObj = session.getAttribute("userId");
    if (userIdObj == null) userIdObj = session.getAttribute("id");

    Integer studentId = null;
    if (userIdObj != null && String.valueOf(userIdObj).matches("\\d+")) {
        studentId = Integer.valueOf(String.valueOf(userIdObj));
    }

    if (studentId == null) {
        out.print("{\"success\":false,\"message\":\"ไม่พบข้อมูลผู้ใช้งานในระบบ กรุณาเข้าสู่ระบบใหม่\"}");
        return;
    }

    // 2. รับค่าจากหน้า Process_ERdiagram.jsp
    String qIdParam = request.getParameter("questionId");
    String scoreParam = request.getParameter("score");
    String maxScoreParam = request.getParameter("maxScore");
    String answerData = request.getParameter("answerData");

    if (qIdParam == null || !qIdParam.trim().matches("\\d+")) {
        out.print("{\"success\":false,\"message\":\"ไม่พบรหัสโจทย์ (questionId)\"}");
        return;
    }

    int questionId = Integer.parseInt(qIdParam.trim());

    BigDecimal score = BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP);
    try {
        if (scoreParam != null && !scoreParam.trim().isEmpty()) {
            score = new BigDecimal(scoreParam.trim()).setScale(2, RoundingMode.HALF_UP);
        }
    } catch (NumberFormatException ignored) {}

    BigDecimal maxScore = BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP);
    try {
        if (maxScoreParam != null && !maxScoreParam.trim().isEmpty()) {
            maxScore = new BigDecimal(maxScoreParam.trim()).setScale(2, RoundingMode.HALF_UP);
        }
    } catch (NumberFormatException ignored) {}

    // 3. บันทึกลงตารางที่ 7 (er_diagram_submissions)
    // ใช้ attempt_no = 1 และ ON DUPLICATE KEY UPDATE เพื่อไม่ให้แถวซ้ำในหน้า StudentsPart.jsp
    String sql =
        "INSERT INTO er_diagram_submissions " +
        "(question_id, student_id, attempt_no, answer_data, score, max_score, status, graded_at) " +
        "VALUES (?, ?, 1, ?, ?, ?, 'GRADED', NOW()) " +
        "ON DUPLICATE KEY UPDATE " +
        "answer_data = VALUES(answer_data), " +
        "score = VALUES(score), " +
        "max_score = VALUES(max_score), " +
        "status = 'GRADED', " +
        "submitted_at = CURRENT_TIMESTAMP, " +
        "graded_at = NOW()";

    try (Connection con = DBConnection.getConnection()) {
        if (con == null) {
            out.print("{\"success\":false,\"message\":\"ไม่สามารถเชื่อมต่อฐานข้อมูลได้\"}");
            return;
        }

        try (PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, questionId);
            ps.setInt(2, studentId);
            if (answerData != null && !answerData.trim().isEmpty()) {
                ps.setString(3, answerData);
            } else {
                ps.setNull(3, Types.LONGVARCHAR);
            }
            ps.setBigDecimal(4, score);
            ps.setBigDecimal(5, maxScore);
            ps.executeUpdate();
        }

        out.print("{\"success\":true,\"message\":\"บันทึกคะแนนลงระบบเรียบร้อยแล้ว\"}");
    } catch (Exception e) {
        e.printStackTrace();
        String msg = e.getMessage() != null ? e.getMessage().replace("\"", "\\\"") : "Database error";
        out.print("{\"success\":false,\"message\":\"บันทึกคะแนนไม่สำเร็จ: " + msg + "\"}");
    }
%>