<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@taglib tagdir="/WEB-INF/tags/" prefix="mytag" %>

<!--อ่านข้อมูลจาก config-->
<mytag:ReadFile />

<!--header หรือ footer ให้ใช้ mytag-->
<mytag:header menu="1" />

<!-- CSS Custom & Bootstrap Icons -->
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
<link rel="stylesheet" href="css/global.css">
<link rel="stylesheet" href="css/pages/Index.css">

<div class="container login-wrapper">
    <div class="card login-card">
        <div class="icon-badge">
            <i class="bi bi-key"></i>
        </div>

        <h3 class="text-center fw-bold text-dark mb-1">เปลี่ยนรหัสผ่าน</h3>
        <p class="text-center text-muted small mb-4">กรุณายืนยันรหัสผ่านเดิมเพื่อตั้งรหัสผ่านใหม่</p>

        <!-- แสดง Alert กรณีเกิดข้อผิดพลาด -->
        <%
            String error = request.getParameter("error");
            if ("wrong_old".equals(error)) {
        %>
            <div class="alert alert-danger text-center small py-2 mb-3" role="alert">
                ชื่อผู้ใช้หรือรหัสผ่านเดิมไม่ถูกต้อง!
            </div>
        <%
            } else if ("mismatch".equals(error)) {
        %>
            <div class="alert alert-danger text-center small py-2 mb-3" role="alert">
                รหัสผ่านใหม่และการยืนยันรหัสผ่านไม่ตรงกัน!
            </div>
        <%
            } else if ("system".equals(error)) {
        %>
            <div class="alert alert-danger text-center small py-2 mb-3" role="alert">
                เกิดข้อผิดพลาดในการเชื่อมต่อระบบ กรุณาลองใหม่อีกครั้ง
            </div>
        <%
            }
        %>

        <form action="process_change_password.jsp" method="post">
            <!-- Username -->
            <div class="mb-3">
                <label for="username" class="form-label fw-semibold small text-dark">Username</label>
                <div class="input-group">
                    <span class="input-group-text"><i class="bi bi-person"></i></span>
                    <input type="text" class="form-control" id="username" name="username" placeholder="กรอกชื่อผู้ใช้งาน" required>
                </div>
            </div>

            <!-- Old Password -->
            <div class="mb-3">
                <label for="old_password" class="form-label fw-semibold small text-dark">รหัสผ่านเดิม</label>
                <div class="input-group">
                    <span class="input-group-text"><i class="bi bi-lock"></i></span>
                    <input type="password" class="form-control" id="old_password" name="old_password" placeholder="กรอกรหัสผ่านเดิม" required>
                </div>
            </div>

            <!-- New Password -->
            <div class="mb-3">
                <label for="new_password" class="form-label fw-semibold small text-dark">รหัสผ่านใหม่</label>
                <div class="input-group">
                    <span class="input-group-text"><i class="bi bi-shield-lock"></i></span>
                    <input type="password" class="form-control" id="new_password" name="new_password" placeholder="กรอกรหัสผ่านใหม่" required>
                </div>
            </div>

            <!-- Confirm New Password -->
            <div class="mb-4">
                <label for="confirm_password" class="form-label fw-semibold small text-dark">ยืนยันรหัสผ่านใหม่</label>
                <div class="input-group">
                    <span class="input-group-text"><i class="bi bi-shield-check"></i></span>
                    <input type="password" class="form-control" id="confirm_password" name="confirm_password" placeholder="กรอกรหัสผ่านใหม่อีกครั้ง" required>
                </div>
            </div>

            <!-- Submit Button -->
            <div class="d-flex justify-content-center mb-3">
                <button type="submit" class="btn btn-primary btn-login">
                    <i class="bi bi-check-circle me-1"></i> ยืนยันการเปลี่ยนรหัสผ่าน
                </button>
            </div>

            <!-- กลับหน้า Login -->
            <div class="text-center mt-2">
                <a href="index.jsp" class="text-decoration-none small fw-semibold text-secondary">
                    <i class="bi bi-arrow-left"></i> กลับไปหน้าเข้าสู่ระบบ
                </a>
            </div>
        </form>
    </div>

    <div class="text-center text-muted small mt-4">
        &copy; 2026 ER Diagram System. All rights reserved.
    </div>
</div>