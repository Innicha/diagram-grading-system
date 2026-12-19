<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.Connection"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="db.DBConnection"%>

<%
    request.setCharacterEncoding("UTF-8");

    String username = request.getParameter("username");
    String oldPass = request.getParameter("old_password");
    String newPass = request.getParameter("new_password");
    String confirmPass = request.getParameter("confirm_password");

    // 1. ตรวจสอบว่ากรอกข้อมูลครบหรือไม่
    if (username == null || oldPass == null || newPass == null || confirmPass == null ||
        username.trim().isEmpty() || oldPass.trim().isEmpty() || newPass.trim().isEmpty()) {
        response.sendRedirect("change_password.jsp?error=system");
        return;
    }

    // 2. ตรวจสอบว่ารหัสผ่านใหม่ทั้ง 2 ช่องตรงกันหรือไม่
    if (!newPass.equals(confirmPass)) {
        response.sendRedirect("change_password.jsp?error=mismatch");
        return;
    }

    Connection con = null;
    PreparedStatement checkStmt = null;
    PreparedStatement updateStmt = null;
    ResultSet rs = null;

    try {
        con = DBConnection.getConnection();

        if (con != null) {
            // 3. ตรวจสอบ Username และรหัสผ่านเดิมในตาราง users
            String checkSql = "SELECT id FROM users WHERE username = ? AND password = ?";
            checkStmt = con.prepareStatement(checkSql);
            checkStmt.setString(1, username);
            checkStmt.setString(2, oldPass);
            rs = checkStmt.executeQuery();

            if (rs.next()) {
                int userId = rs.getInt("id");

                // 4. ถ้ารหัสผ่านเดิมถูกต้อง ทำการอัปเดตรหัสผ่านใหม่
                String updateSql = "UPDATE users SET password = ? WHERE id = ?";
                updateStmt = con.prepareStatement(updateSql);
                updateStmt.setString(1, newPass);
                updateStmt.setInt(2, userId);

                int rowsUpdated = updateStmt.executeUpdate();
                if (rowsUpdated > 0) {
                    // เปลี่ยนรหัสสำเร็จ กลับไปหน้า Login พร้อมข้อความแจ้งเตือน
                    response.sendRedirect("index.jsp?msg=changed");
                } else {
                    response.sendRedirect("change_password.jsp?error=system");
                }
            } else {
                // ชื่อผู้ใช้หรือรหัสผ่านเดิมไม่ถูกต้อง
                response.sendRedirect("change_password.jsp?error=wrong_old");
            }
        } else {
            response.sendRedirect("change_password.jsp?error=system");
        }

    } catch (Exception e) {
        e.printStackTrace();
        response.sendRedirect("change_password.jsp?error=system");
    } finally {
        if (rs != null) try { rs.close(); } catch (Exception e) {}
        if (checkStmt != null) try { checkStmt.close(); } catch (Exception e) {}
        if (updateStmt != null) try { updateStmt.close(); } catch (Exception e) {}
        if (con != null) try { con.close(); } catch (Exception e) {}
    }
%>