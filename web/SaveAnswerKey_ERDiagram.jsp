<%@page import="java.io.*"%>
<%@page import="java.nio.file.*"%>
<%@page import="java.nio.charset.StandardCharsets"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="java.math.BigDecimal"%>
<%@page import="java.math.RoundingMode"%>
<%@page import="db.DBConnection"%>
<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%><%!
    private static String jsonEscape(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\n", "\\n")
                .replace("\r", "\\r");
    }

    private static class ParsedMultipart {
        Map<String, String> fields = new HashMap<String, String>();
        String pdfFileName = null;
        byte[] pdfBytes = null;
    }

    private static int indexOfBytes(byte[] data, byte[] pattern, int start) {
        outer:
        for (int i = start; i <= data.length - pattern.length; i++) {
            for (int j = 0; j < pattern.length; j++) {
                if (data[i + j] != pattern[j]) continue outer;
            }
            return i;
        }
        return -1;
    }

    private static ParsedMultipart parseMultipartFallback(HttpServletRequest req) throws IOException {
        ParsedMultipart result = new ParsedMultipart();
        String contentType = req.getContentType();
        if (contentType == null || !contentType.toLowerCase().contains("multipart/form-data")) {
            return result;
        }

        String boundary = null;
        for (String param : contentType.split(";")) {
            param = param.trim();
            if (param.startsWith("boundary=")) {
                boundary = param.substring("boundary=".length()).trim();
                if (boundary.startsWith("\"") && boundary.endsWith("\"") && boundary.length() >= 2) {
                    boundary = boundary.substring(1, boundary.length() - 1);
                }
            }
        }
        if (boundary == null || boundary.isEmpty()) return result;

        byte[] rawBody;
        try (InputStream is = req.getInputStream();
             ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[8192];
            int bytesRead;
            while ((bytesRead = is.read(buffer)) != -1) {
                baos.write(buffer, 0, bytesRead);
            }
            rawBody = baos.toByteArray();
        }

        byte[] boundaryBytes = ("--" + boundary).getBytes(StandardCharsets.ISO_8859_1);
        byte[] headerSep = "\r\n\r\n".getBytes(StandardCharsets.ISO_8859_1);

        int pos = indexOfBytes(rawBody, boundaryBytes, 0);
        while (pos != -1) {
            int partStart = pos + boundaryBytes.length;
            if (partStart + 2 <= rawBody.length && rawBody[partStart] == '-' && rawBody[partStart + 1] == '-') {
                break;
            }
            if (partStart + 2 <= rawBody.length && rawBody[partStart] == '\r' && rawBody[partStart + 1] == '\n') {
                partStart += 2;
            }

            int headerEnd = indexOfBytes(rawBody, headerSep, partStart);
            if (headerEnd == -1) break;

            String headersText = new String(rawBody, partStart, headerEnd - partStart, StandardCharsets.UTF_8);
            int contentStart = headerEnd + headerSep.length;

            int nextBoundary = indexOfBytes(rawBody, boundaryBytes, contentStart);
            if (nextBoundary == -1) break;

            int contentEnd = nextBoundary;
            if (contentEnd >= 2 && rawBody[contentEnd - 2] == '\r' && rawBody[contentEnd - 1] == '\n') {
                contentEnd -= 2;
            }

            String fieldName = null;
            String fileName = null;
            for (String line : headersText.split("\r\n")) {
                String lower = line.toLowerCase();
                if (lower.startsWith("content-disposition:")) {
                    for (String token : line.split(";")) {
                        token = token.trim();
                        if (token.startsWith("name=")) {
                            fieldName = token.substring(5).replace("\"", "").trim();
                        } else if (token.startsWith("filename=")) {
                            fileName = token.substring(9).replace("\"", "").trim();
                        }
                    }
                }
            }

            if (fieldName != null) {
                byte[] partData = Arrays.copyOfRange(rawBody, contentStart, contentEnd);
                if (fileName != null && !fileName.isEmpty()) {
                    Path p = Paths.get(fileName).getFileName();
                    result.pdfFileName = (p != null) ? p.toString() : fileName;
                    result.pdfBytes = partData;
                } else {
                    result.fields.put(fieldName, new String(partData, StandardCharsets.UTF_8));
                }
            }

            pos = nextBoundary;
        }
        return result;
    }

    private static Integer resolveUserId(HttpSession session, Connection con) {
        if (session == null) return null;

        String[] idKeys = {"userId", "id", "user_id", "teacherId"};
        for (String key : idKeys) {
            Object val = session.getAttribute(key);
            if (val instanceof Number) return ((Number) val).intValue();
            if (val != null && String.valueOf(val).matches("\\d+")) {
                return Integer.parseInt(String.valueOf(val));
            }
        }

        Object usernameObj = session.getAttribute("username");
        if (usernameObj != null && !String.valueOf(usernameObj).trim().isEmpty()) {
            try (PreparedStatement ps = con.prepareStatement("SELECT id FROM users WHERE username = ? LIMIT 1")) {
                ps.setString(1, String.valueOf(usernameObj).trim());
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return rs.getInt("id");
                }
            } catch (Exception ignored) {}
        }
        return null;
    }
%><%
    request.setCharacterEncoding("UTF-8");
    response.setContentType("application/json; charset=UTF-8");

    String questionIdParam = request.getParameter("questionId");
    if (questionIdParam == null || questionIdParam.trim().isEmpty()) {
        questionIdParam = request.getParameter("id");
    }
    if (questionIdParam == null || questionIdParam.trim().isEmpty()) {
        questionIdParam = request.getParameter("question_id");
    }

    String questionName = request.getParameter("questionName");
    String questionSec = request.getParameter("questionSec");
    String answerData = request.getParameter("answerData");
    String gradingCriteria = request.getParameter("gradingCriteria");
    String maxScoreParam = request.getParameter("maxScore");

    String uploadedOrigName = null;
    byte[] uploadedFileBytes = null;

    String contentType = request.getContentType();
    if (contentType != null && contentType.toLowerCase().contains("multipart/form-data")) {
        try {
            ParsedMultipart parsed = parseMultipartFallback(request);
            if (questionIdParam == null || questionIdParam.trim().isEmpty()) questionIdParam = parsed.fields.get("questionId");
            if (questionIdParam == null || questionIdParam.trim().isEmpty()) questionIdParam = parsed.fields.get("id");
            if (questionIdParam == null || questionIdParam.trim().isEmpty()) questionIdParam = parsed.fields.get("question_id");
            if (questionName == null || questionName.trim().isEmpty()) questionName = parsed.fields.get("questionName");
            if (questionSec == null || questionSec.trim().isEmpty()) questionSec = parsed.fields.get("questionSec");
            if (answerData == null || answerData.trim().isEmpty()) answerData = parsed.fields.get("answerData");
            if (gradingCriteria == null || gradingCriteria.trim().isEmpty()) gradingCriteria = parsed.fields.get("gradingCriteria");
            if (maxScoreParam == null || maxScoreParam.trim().isEmpty()) maxScoreParam = parsed.fields.get("maxScore");
            if (parsed.pdfBytes != null && parsed.pdfBytes.length > 0) {
                uploadedOrigName = parsed.pdfFileName;
                uploadedFileBytes = parsed.pdfBytes;
            }
        } catch (Exception ex) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            String exMsg = ex.getMessage() != null ? ex.getMessage() : ex.getClass().getSimpleName();
            out.print("{\"success\":false,\"message\":\"อ่านข้อมูลฟอร์มไม่สำเร็จ: " + jsonEscape(exMsg) + "\"}");
            return;
        }
    }

    if (answerData == null || answerData.trim().isEmpty()) {
        response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
        out.print("{\"success\":false,\"message\":\"ไม่พบข้อมูลเฉลยที่จะบันทึก\"}");
        return;
    }

    // ถ้าไม่ได้ส่ง gradingCriteria มา ให้ใช้ค่าเริ่มต้นแบบ PER_CELL
    if (gradingCriteria == null || gradingCriteria.trim().isEmpty()) {
        gradingCriteria = "{\"mode\":\"PER_CELL\",\"gradingOrder\":\"ENTITY_FIRST_THEN_ATTRIBUTES_AND_KEY\",\"failRowIfEntityWrong\":true,\"checkKeyType\":true,\"scorePerCell\":1}";
    }

    String cleanQid = questionIdParam == null ? "" : questionIdParam.replaceAll("[^0-9]", "");
    boolean isNewQuestion = cleanQid.isEmpty();

    if (isNewQuestion && (questionName == null || questionName.trim().isEmpty())) {
        if (uploadedOrigName != null && !uploadedOrigName.trim().isEmpty()) {
            questionName = uploadedOrigName.replaceFirst("(?i)\\.pdf$", "").trim();
        }
        if (questionName == null || questionName.trim().isEmpty()) {
            questionName = "ER Diagram";
        }
        if (questionName.length() > 100) {
            questionName = questionName.substring(0, 100);
        }
    }

    // คะแนนเต็มแบบรายช่อง (รองรับทศนิยม เช่น 0.5)
    BigDecimal maxScore = BigDecimal.ZERO;
    try {
        if (maxScoreParam != null && !maxScoreParam.trim().isEmpty()) {
            maxScore = new BigDecimal(maxScoreParam.trim()).setScale(2, RoundingMode.HALF_UP);
        }
    } catch (NumberFormatException ignored) {}

    if (maxScore.compareTo(BigDecimal.ZERO) <= 0) {
        response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
        out.print("{\"success\":false,\"message\":\"คะแนนเต็มรวมต้องมากกว่า 0\"}");
        return;
    }

    int maxScoreInt = maxScore.setScale(0, RoundingMode.HALF_UP).intValue();

    if (uploadedFileBytes != null && uploadedFileBytes.length > 0) {
        if (uploadedOrigName == null || !uploadedOrigName.toLowerCase().endsWith(".pdf")) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"success\":false,\"message\":\"อนุญาตให้อัปโหลดเฉพาะไฟล์ .pdf เท่านั้น\"}");
            return;
        }
    }

    Connection con = null;
    try {
        con = DBConnection.getConnection();
        if (con == null) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"success\":false,\"message\":\"ไม่สามารถเชื่อมต่อฐานข้อมูลได้\"}");
            return;
        }

        con.setAutoCommit(false);
        Integer createdBy = resolveUserId(session, con);
        int questionId;

        if (isNewQuestion) {
            String insertQ = "INSERT INTO questions (question_type, name, point, sec, status) VALUES ('ER_DIAGRAM', ?, ?, ?, 'ON')";
            try (PreparedStatement psNewQ = con.prepareStatement(insertQ, Statement.RETURN_GENERATED_KEYS)) {
                psNewQ.setString(1, questionName.trim());
                psNewQ.setInt(2, maxScoreInt);
                if (questionSec != null && !questionSec.trim().isEmpty()) {
                    psNewQ.setString(3, questionSec.trim());
                } else {
                    psNewQ.setNull(3, Types.VARCHAR);
                }
                psNewQ.executeUpdate();

                try (ResultSet keys = psNewQ.getGeneratedKeys()) {
                    if (keys.next()) {
                        questionId = keys.getInt(1);
                    } else {
                        throw new SQLException("ไม่สามารถสร้างรหัสโจทย์ (Question ID) อัตโนมัติได้");
                    }
                }
            }
        } else {
            questionId = Integer.parseInt(cleanQid);
        }

        String savedPdfFileName = null;
        if (uploadedFileBytes != null && uploadedFileBytes.length > 0) {
            String uploadDirPath = application.getRealPath("/uploads");
            if (uploadDirPath == null) {
                uploadDirPath = System.getProperty("java.io.tmpdir") + File.separator + "uploads";
            }
            File uploadDir = new File(uploadDirPath);
            if (!uploadDir.exists()) uploadDir.mkdirs();

            savedPdfFileName = "er_q" + questionId + "_" + System.currentTimeMillis() + ".pdf";
            File targetFile = new File(uploadDir, savedPdfFileName);
            Files.write(targetFile.toPath(), uploadedFileBytes);
        }

        // จุดที่ 1: เติม "uploads/" นำหน้าชื่อไฟล์ก่อนบันทึกลง DB
        String dbPdfPath = (savedPdfFileName != null) ? ("uploads/" + savedPdfFileName) : null;

        // จุดที่ 2: อัปเดตชื่อโจทย์ (name), คะแนน (point) และไฟล์ (pdf_file)
        if (dbPdfPath != null) {
            try (PreparedStatement psQ = con.prepareStatement(
                    "UPDATE questions SET name = COALESCE(NULLIF(?, ''), name), point = ?, pdf_file = ? WHERE id = ?")) {
                psQ.setString(1, questionName != null ? questionName.trim() : "");
                psQ.setInt(2, maxScoreInt);
                psQ.setString(3, dbPdfPath);
                psQ.setInt(4, questionId);
                psQ.executeUpdate();
            }
        } else if (!isNewQuestion) {
            try (PreparedStatement psQ = con.prepareStatement(
                    "UPDATE questions SET name = COALESCE(NULLIF(?, ''), name), point = ? WHERE id = ?")) {
                psQ.setString(1, questionName != null ? questionName.trim() : "");
                psQ.setInt(2, maxScoreInt);
                psQ.setInt(3, questionId);
                psQ.executeUpdate();
            }
        }

        String sql = "INSERT INTO er_diagram_answers (question_id, answer_data, grading_criteria, max_score, created_by) "
                   + "VALUES (?, ?, ?, ?, ?) "
                   + "ON DUPLICATE KEY UPDATE "
                   + "answer_data = VALUES(answer_data), "
                   + "grading_criteria = VALUES(grading_criteria), "
                   + "max_score = VALUES(max_score), "
                   + "created_by = COALESCE(VALUES(created_by), created_by)";

        try (PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, questionId);
            ps.setString(2, answerData);
            ps.setString(3, gradingCriteria);
            ps.setBigDecimal(4, maxScore);
            if (createdBy != null) {
                ps.setInt(5, createdBy);
            } else {
                ps.setNull(5, Types.INTEGER);
            }
            ps.executeUpdate();
        }

        con.commit();

        String pdfJsonField = savedPdfFileName != null ? ",\"pdfFile\":\"" + jsonEscape(savedPdfFileName) + "\"" : "";
        out.print("{\"success\":true,\"questionId\":" + questionId + ",\"maxScore\":" + maxScore.toPlainString() + ",\"message\":\"บันทึกโจทย์ (ID: " + questionId + ") และเฉลยแบบรายช่อง (" + maxScore.toPlainString() + " คะแนน) เรียบร้อยแล้ว\"" + pdfJsonField + "}");

    } catch (Exception e) {
        if (con != null) {
            try { con.rollback(); } catch (Exception ignored) {}
        }
        e.printStackTrace();
        response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
        String errMsg = e.getMessage() != null ? e.getMessage() : e.getClass().getSimpleName();
        out.print("{\"success\":false,\"message\":\"เกิดข้อผิดพลาดในการบันทึก: " + jsonEscape(errMsg) + "\"}");
    } finally {
        if (con != null) {
            try { con.close(); } catch (Exception ignored) {}
        }
    }
%>