<%@page import="java.sql.*"%>
<%@page import="db.DBConnection"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@taglib tagdir="/WEB-INF/tags/" prefix="mytag"%>

<%!
    private String escHtml(String value) {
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

    String message = "";
    String messageType = "";
    String action = request.getParameter("action");

    Connection actionCon = null;
    PreparedStatement actionPs = null;

    try {
        if (action != null) {
            actionCon = DBConnection.getConnection();

            /* ========================= DELETE STUDENT ========================= */
            if ("delete".equals(action)) {
                String userId = request.getParameter("user_id");

                if (userId == null || userId.trim().isEmpty()) {
                    throw new Exception("ไม่พบรหัสนักศึกษาที่ต้องการลบ");
                }

                String sql = "DELETE FROM users WHERE id = ? AND role = 'student'";

                actionPs = actionCon.prepareStatement(sql);
                actionPs.setInt(1, Integer.parseInt(userId));

                int result = actionPs.executeUpdate();

                actionPs.close();
                actionPs = null;

                if (result > 0) {
                    response.sendRedirect(request.getRequestURI() + "?success=deleted");
                } else {
                    response.sendRedirect(request.getRequestURI() + "?success=delete_failed");
                }
                return;
            }

            /* ========================= RESET PASSWORD ========================= */
            if ("resetPassword".equals(action)) {
                String userId = request.getParameter("user_id");
                String newPassword = request.getParameter("new_password");
                String confirmPassword = request.getParameter("confirm_password");

                if (userId == null || userId.trim().isEmpty()) {
                    throw new Exception("ไม่พบข้อมูลนักศึกษาที่ต้องการรีเซ็ตรหัสผ่าน");
                }
                if (newPassword == null || newPassword.trim().isEmpty()) {
                    throw new Exception("กรุณากรอกรหัสผ่านใหม่");
                }
                if (newPassword.length() > 255) {
                    throw new Exception("รหัสผ่านใหม่ต้องยาวไม่เกิน 255 ตัวอักษร");
                }
                if (confirmPassword == null || !newPassword.equals(confirmPassword)) {
                    throw new Exception("รหัสผ่านใหม่และยืนยันรหัสผ่านไม่ตรงกัน");
                }

                String sql = "UPDATE users SET password = ? WHERE id = ? AND role = 'student'";

                actionPs = actionCon.prepareStatement(sql);
                actionPs.setString(1, newPassword);
                actionPs.setInt(2, Integer.parseInt(userId.trim()));

                int result = actionPs.executeUpdate();

                actionPs.close();
                actionPs = null;

                if (result > 0) {
                    response.sendRedirect(request.getRequestURI() + "?success=reset");
                } else {
                    response.sendRedirect(request.getRequestURI() + "?success=reset_failed");
                }
                return;
            }
        }
    } catch (Exception e) {
        message = e.getMessage();
        messageType = "danger";
    } finally {
        if (actionPs != null) {
            try { actionPs.close(); } catch (Exception e) {}
        }
        if (actionCon != null) {
            try { actionCon.close(); } catch (Exception e) {}
        }
    }

    String success = request.getParameter("success");

    if ("deleted".equals(success)) {
        message = "ลบข้อมูลนักศึกษาเรียบร้อยแล้ว";
        messageType = "success";
    } else if ("delete_failed".equals(success)) {
        message = "ไม่พบข้อมูลนักศึกษาที่ต้องการลบ";
        messageType = "danger";
    } else if ("reset".equals(success)) {
        message = "เปลี่ยนรหัสผ่านนักศึกษาเรียบร้อยแล้ว";
        messageType = "success";
    } else if ("reset_failed".equals(success)) {
        message = "ไม่พบข้อมูลนักศึกษาที่ต้องการรีเซ็ตรหัสผ่าน";
        messageType = "danger";
    }
%>

<mytag:ReadFile />
<mytag:header menu="4"/>
<mytag:check_login />

<!DOCTYPE html>
<html lang="th">
<head>
    <meta http-equiv="Content-Type" content="text/html; charset=UTF-8">
    <title>จัดการนักศึกษา</title>

    <!-- FontAwesome -->
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">

    <!-- Google Fonts -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Sarabun:wght@300;400;500;600;700&display=swap">

    <!-- Bootstrap Icons -->
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">

    <!-- Bootstrap -->
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/bootstrap.min.css">

    <!-- Global CSS -->
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/global.css">

    <!-- StudentView CSS -->
    <link rel="stylesheet" href="${pageContext.request.contextPath}/css/pages/StudentView.css">
</head>

<body>
    <div class="container teacher-page py-4">

        <%-- Notification Message --%>
        <%
            String flashMessage = (String) session.getAttribute("message");
            String flashMessageType = (String) session.getAttribute("messageType");
            session.removeAttribute("message");
            session.removeAttribute("messageType");
        %>

        <% if (flashMessage != null) { %>
            <div class="alert alert-<%= flashMessageType == null ? "success" : flashMessageType %> alert-dismissible fade show" role="alert">
                <%= flashMessage %>
                <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
            </div>
        <% } %>

        <% if (!message.isEmpty()) { %>
            <div class="alert alert-<%= messageType %> alert-dismissible fade show" role="alert">
                <%= message %>
                <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
            </div>
        <% } %>

        <!-- Header -->
        <div class="page-header">
            <div class="page-header-left">
                <div class="icon-box-header">
                    <i class="bi bi-people-fill"></i>
                </div>
                <div>
                    <h3 class="header-title">จัดการนักศึกษา</h3>
                    <p class="header-subtitle">ดูรายชื่อนักศึกษา จัดการเซกชัน รีเซ็ตรหัสผ่าน และนำเข้าข้อมูลนักศึกษา</p>
                </div>
            </div>
        </div>

        <!-- Student Table Card -->
        <div class="main-card student-card">
            <div class="controls-bar">
                <div class="controls-left">
                    <div class="filter-group">
                        <i class="bi bi-funnel filter-icon"></i>
                        <span class="filter-label">เลือกเซกชัน</span>
                        <select class="custom-select">
                            <option value="">ทั้งหมด</option>
                        </select>
                    </div>

                    <div class="search-box">
                        <i class="bi bi-search search-icon"></i>
                        <input type="text" class="custom-input" placeholder="ค้นหารหัสนักศึกษา / ชื่อ...">
                    </div>
                </div>

                <div class="total-badge">
                    <i class="bi bi-people-fill"></i>
                    <span>ทั้งหมด 35 รายการ</span>
                </div>
            </div>

            <div class="custom-table-container">
                <table class="custom-table">
                    <thead>
                        <tr>
                            <th style="width:20%;">ID (รหัสนักศึกษา)</th>
                            <th style="width:25%;">NAME (ชื่อ-นามสกุล)</th>
                            <th style="width:10%;">STATUS</th>
                            <th style="width:10%; text-align:center;">SEC</th>
                            <th style="width:18%; text-align:center;">RESET PASSWORD</th>
                            <th style="width:12%; text-align:center;">DELETE</th>
                        </tr>
                    </thead>

                    <tbody>
                        <%
                            Connection con = null;
                            PreparedStatement ps = null;
                            ResultSet rs = null;
                            int totalCount = 0;

                            try {
                                con = DBConnection.getConnection();

                                String sql = "SELECT u.id, u.username, u.full_name, u.status, u.sec "
                                        + "FROM users u "
                                        + "WHERE u.role = 'student' "
                                        + "ORDER BY u.sec ASC, u.username ASC";

                                ps = con.prepareStatement(sql);
                                rs = ps.executeQuery();

                                boolean hasData = false;

                                while (rs.next()) {
                                    hasData = true;
                                    totalCount++;

                                    int userId = rs.getInt("id");
                                    String username = rs.getString("username");
                                    String fullName = rs.getString("full_name");
                                    String secName = rs.getString("sec");

                                    String status = rs.getString("status");

                                    if (status == null) {
                                        status = "ON";
                                    }

                                    if (secName == null) {
                                        secName = "-";
                                    }
                        %>
                                    <tr>
                                        <td class="student-id"><%= username %></td>
                                        <td class="student-name"><%= fullName %></td>

                                        <td class="text-center">
                                            <form action="UpdateStudentStatus.jsp" method="post">
                                                <input type="hidden" name="user_id" value="<%= userId %>">

                                                <div class="status-toggle">
                                                    <label class="status-option">
                                                        <input type="radio" name="status" value="ON" <%= "ON".equals(status) ? "checked" : "" %> onchange="this.form.submit()">
                                                        <span>On</span>
                                                    </label>

                                                    <label class="status-option">
                                                        <input type="radio" name="status" value="OFF" <%= "OFF".equals(status) ? "checked" : "" %> onchange="this.form.submit()">
                                                        <span>Off</span>
                                                    </label>
                                                </div>
                                            </form>
                                        </td>

                                        <td class="text-center student-sec"><%= secName %></td>

                                        <!-- RESET PASSWORD -->
                                        <td class="text-center">
                                            <button type="button"
                                                    class="btn-reset-password"
                                                    onclick="openResetPasswordModal(this)"
                                                    data-user-id="<%= userId %>"
                                                    data-username="<%= escHtml(username) %>"
                                                    data-full-name="<%= escHtml(fullName) %>">
                                                <i class="bi bi-key"></i> รีเซ็ตรหัสผ่าน
                                            </button>
                                        </td>

                                        <!-- DELETE -->
                                        <td class="text-center">
                                            <form method="post"
                                                  action="<%= request.getRequestURI() %>"
                                                  onsubmit="return confirm('คุณต้องการลบนักศึกษารายนี้ใช่หรือไม่?');"
                                                  class="action-form">
                                                <input type="hidden" name="action" value="delete">
                                                <input type="hidden" name="user_id" value="<%= userId %>">

                                                <button type="submit" class="btn-delete" title="ลบข้อมูล">
                                                    <i class="bi bi-trash3"></i>
                                                </button>
                                            </form>
                                        </td>
                                    </tr>
                        <%
                                }

                                if (!hasData) {
                        %>
                                    <tr>
                                        <td colspan="7" class="empty-state">ไม่พบข้อมูลนักศึกษาในระบบ</td>
                                    </tr>
                        <%
                                }
                            } catch (Exception e) {
                                out.println("<tr><td colspan='7' class='error-state'>เกิดข้อผิดพลาด: " + e.getMessage() + "</td></tr>");
                            } finally {
                                if (rs != null) try { rs.close(); } catch (Exception e) {}
                                if (ps != null) try { ps.close(); } catch (Exception e) {}
                                if (con != null) try { con.close(); } catch (Exception e) {}
                            }
                        %>
                    </tbody>
                </table>
            </div>

            <div class="table-footer">
                แสดง 1 - <%= totalCount %> จาก <%= totalCount %> รายการ
            </div>
        </div>

        <!-- Import & Manual Section -->
        <!-- Import & Manual Section -->
        <div class="main-card excel-card mt-4">
            <form action="ImportStudents.jsp" method="post" enctype="multipart/form-data">

                <!-- Excel Import Section -->
                <div class="import-section">
                    <div class="excel-left">
                        <div class="excel-badge-icon">
                            <i class="fa-solid fa-file-excel"></i>
                            <span class="badge-sub-icon"><i class="fa-solid fa-cloud-arrow-up"></i></span>
                        </div>

                        <div class="excel-info">
                            <h5>นำเข้าข้อมูลนักศึกษา (Excel Import)</h5>
                            <p>อัปโหลดไฟล์รายชื่อนักศึกษา (.xlsx)</p>
                            <small>รองรับเฉพาะไฟล์ .xlsx เท่านั้น</small>
                        </div>
                    </div>

                    <div class="excel-form">
                        <div class="file-picker">
                            <label for="excelFile" class="btn-choose-file">
                                <i class="fa-regular fa-folder-open"></i>
                                เลือกไฟล์
                            </label>

                            <span class="file-name" id="fileNameLabel">ไม่ได้เลือกไฟล์</span>

                            <input type="file"
                                   name="excel_file[]"
                                   id="excelFile"
                                   accept=".xlsx"
                                   class="d-none"
                                   onchange="document.getElementById('fileNameLabel').textContent = this.files[0] ? this.files[0].name : 'ไม่ได้เลือกไฟล์'">
                        </div>
                    </div>
                </div>

                <!-- Divider -->
                <div class="import-divider">
                    <span>หรือ</span>
                </div>

                <!-- Manual Import Section -->
                <div class="manual-section">
                    <div class="manual-title">
                        <div class="manual-icon">
                            <i class="fa-solid fa-user"></i>
                            <span class="badge-sub-icon"><i class="fa-solid fa-plus"></i></span>
                        </div>

                        <div class="manual-info">
                            <h5>เพิ่มนักศึกษา (Manual)</h5>
                            <small>กรอกข้อมูลนักศึกษาแล้วกดบันทึก</small>
                        </div>
                    </div>

                    <div class="manual-fields">
                        <div class="manual-input">
                            <label>รหัสนักศึกษา</label>
                            <div class="input-with-icon">
                                <i class="fa-solid fa-graduation-cap"></i>
                                <input type="text" name="student_id" placeholder="กรอกรหัสนักศึกษา">
                            </div>
                        </div>

                        <div class="manual-input">
                            <label>ชื่อ-นามสกุล</label>
                            <div class="input-with-icon">
                                <i class="fa-regular fa-user"></i>
                                <input type="text" name="full_name" placeholder="กรอกชื่อ-นามสกุล">
                            </div>
                        </div>

                        <div class="manual-input">
                            <label>SEC</label>
                            <div class="input-with-icon">
                                <i class="fa-solid fa-city"></i>
                                <input type="text" name="sec" placeholder="กรอก SEC">
                            </div>
                        </div>
                    </div>
                </div>

                <!-- Save Button -->
                <div class="save-row">
                    <button type="submit" class="btn-save-student">
                        <i class="fa-regular fa-floppy-disk"></i>
                        บันทึกข้อมูล
                    </button>
                </div>

            </form>
        </div>
    </div>

    <!-- Reset Password Modal -->
    <div id="resetPasswordModal" class="rp-modal-backdrop" aria-hidden="true" role="dialog" aria-modal="true" aria-labelledby="resetPasswordModalLabel">
        <div class="rp-modal-dialog">
            <form method="post" action="<%= request.getRequestURI() %>" id="resetPasswordForm" novalidate>
                <div class="rp-modal-header">
                    <h5 id="resetPasswordModalLabel">
                        <i class="bi bi-key-fill me-2"></i>ตั้งรหัสผ่านใหม่ให้นักศึกษา
                    </h5>
                    <button type="button" class="rp-close-btn" onclick="closeResetPasswordModal()" aria-label="Close">&times;</button>
                </div>

                <div class="rp-modal-body">
                    <input type="hidden" name="action" value="resetPassword">
                    <input type="hidden" name="user_id" id="resetUserId">

                    <div class="alert alert-light border mb-3">
                        <div><strong>รหัสนักศึกษา:</strong> <span id="resetStudentUsername">-</span></div>
                        <div><strong>ชื่อ-นามสกุล:</strong> <span id="resetStudentName">-</span></div>
                    </div>

                    <div id="resetPasswordError" class="alert alert-danger py-2" role="alert" style="display: none;"></div>

                    <div class="mb-3">
                        <label for="newPasswordInput" class="form-label">รหัสผ่านใหม่</label>
                        <div class="input-group">
                            <input type="password"
                                   class="form-control"
                                   id="newPasswordInput"
                                   name="new_password"
                                   placeholder="กรอกรหัสผ่านใหม่"
                                   maxlength="255"
                                   autocomplete="new-password"
                                   required>
                            <button class="btn btn-outline-secondary toggle-password"
                                    type="button"
                                    data-target="newPasswordInput"
                                    aria-label="แสดงหรือซ่อนรหัสผ่าน">
                                <i class="bi bi-eye"></i>
                            </button>
                        </div>
                    </div>

                    <div class="mb-2">
                        <label for="confirmPasswordInput" class="form-label">ยืนยันรหัสผ่านใหม่</label>
                        <div class="input-group">
                            <input type="password"
                                   class="form-control"
                                   id="confirmPasswordInput"
                                   name="confirm_password"
                                   placeholder="กรอกรหัสผ่านใหม่อีกครั้ง"
                                   maxlength="255"
                                   autocomplete="new-password"
                                   required>
                            <button class="btn btn-outline-secondary toggle-password"
                                    type="button"
                                    data-target="confirmPasswordInput"
                                    aria-label="แสดงหรือซ่อนรหัสผ่าน">
                                <i class="bi bi-eye"></i>
                            </button>
                        </div>
                    </div>
                </div>

                <div class="rp-modal-footer">
                    <button type="button" class="btn btn-secondary" onclick="closeResetPasswordModal()">ยกเลิก</button>
                    <button type="submit" class="btn btn-primary">
                        <i class="bi bi-check-lg me-1"></i>บันทึกรหัสผ่านใหม่
                    </button>
                </div>
            </form>
        </div>
    </div>

    <script src="js/bootstrap.bundle.min.js"></script>
    <script>
        const resetModalEl = document.getElementById('resetPasswordModal');
        const resetForm = document.getElementById('resetPasswordForm');
        const resetUserIdInput = document.getElementById('resetUserId');
        const resetStudentUsername = document.getElementById('resetStudentUsername');
        const resetStudentName = document.getElementById('resetStudentName');
        const newPasswordInput = document.getElementById('newPasswordInput');
        const confirmPasswordInput = document.getElementById('confirmPasswordInput');
        const resetPasswordError = document.getElementById('resetPasswordError');

        function showResetError(msg) {
            resetPasswordError.textContent = msg;
            resetPasswordError.style.display = 'block';
        }

        function hideResetError() {
            resetPasswordError.textContent = '';
            resetPasswordError.style.display = 'none';
        }

        function resetPasswordVisibility(inputEl) {
            inputEl.type = 'password';
            const btn = resetModalEl.querySelector('.toggle-password[data-target="' + inputEl.id + '"]');
            if (btn) {
                const icon = btn.querySelector('i');
                if (icon) {
                    icon.classList.remove('bi-eye-slash');
                    icon.classList.add('bi-eye');
                }
            }
        }

        function openResetPasswordModal(button) {
            if (!resetModalEl || !button) return;

            resetForm.reset();
            hideResetError();
            resetPasswordVisibility(newPasswordInput);
            resetPasswordVisibility(confirmPasswordInput);

            resetUserIdInput.value = button.getAttribute('data-user-id') || '';
            resetStudentUsername.textContent = button.getAttribute('data-username') || '-';
            resetStudentName.textContent = button.getAttribute('data-full-name') || '-';

            resetModalEl.classList.add('is-open');
            resetModalEl.setAttribute('aria-hidden', 'false');
            document.body.style.overflow = 'hidden';

            setTimeout(function () {
                newPasswordInput.focus();
            }, 50);
        }

        function closeResetPasswordModal() {
            if (!resetModalEl) return;
            resetModalEl.classList.remove('is-open');
            resetModalEl.setAttribute('aria-hidden', 'true');
            document.body.style.overflow = '';
        }

        if (resetModalEl) {
            resetModalEl.addEventListener('click', function (event) {
                if (event.target === resetModalEl) {
                    closeResetPasswordModal();
                }
            });
        }

        document.addEventListener('keydown', function (event) {
            if (event.key === 'Escape' && resetModalEl && resetModalEl.classList.contains('is-open')) {
                closeResetPasswordModal();
            }
        });

        document.querySelectorAll('#resetPasswordModal .toggle-password').forEach(function (btn) {
            btn.addEventListener('click', function () {
                const targetId = btn.getAttribute('data-target');
                const input = document.getElementById(targetId);
                const icon = btn.querySelector('i');
                if (!input || !icon) return;

                if (input.type === 'password') {
                    input.type = 'text';
                    icon.classList.remove('bi-eye');
                    icon.classList.add('bi-eye-slash');
                } else {
                    input.type = 'password';
                    icon.classList.remove('bi-eye-slash');
                    icon.classList.add('bi-eye');
                }
            });
        });

        if (resetForm) {
            resetForm.addEventListener('submit', function (event) {
                const newPass = newPasswordInput.value;
                const confirmPass = confirmPasswordInput.value;

                if (!resetUserIdInput.value.trim()) {
                    event.preventDefault();
                    showResetError('ไม่พบรหัสนักศึกษา กรุณาปิดหน้าต่างแล้วลองใหม่');
                    return;
                }
                if (newPass.trim() === '') {
                    event.preventDefault();
                    showResetError('กรุณากรอกรหัสผ่านใหม่');
                    newPasswordInput.focus();
                    return;
                }
                if (newPass.length > 255) {
                    event.preventDefault();
                    showResetError('รหัสผ่านใหม่ต้องยาวไม่เกิน 255 ตัวอักษร');
                    newPasswordInput.focus();
                    return;
                }
                if (newPass !== confirmPass) {
                    event.preventDefault();
                    showResetError('รหัสผ่านใหม่และยืนยันรหัสผ่านไม่ตรงกัน');
                    confirmPasswordInput.focus();
                    return;
                }

                hideResetError();
            });
        }
    </script>
</body>
</html>