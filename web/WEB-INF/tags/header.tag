<%@tag pageEncoding="UTF-8"%>
<%@attribute name="menu" required="true"%> 

<%
    Object roleObj = session.getAttribute("Role");
    String role = (roleObj != null) ? roleObj.toString().trim().toLowerCase() : "";
    boolean isTeacher = "teacher".equals(role);
    boolean isStudent = "student".equals(role);
%>

<link href="./css/bootstrap.min.css" rel="stylesheet">

<nav class="navbar navbar-expand-lg navbar-dark custom-navbar">
    <div class="container">
        <div class="collapse navbar-collapse" id="navbarMenu">
            <ul class="navbar-nav ms-auto">
                <!-- แสดงทุกสถานะ -->
                <li class="nav-item">
                    <a class="nav-link <%= "1".equals(menu) ? "active" : "" %>" href="index.jsp">INDEX</a>
                </li>

                <!-- แสดงเฉพาะ Teacher (ทุกหน้ายกเว้น STUDENTSPART) -->
                <% if (isTeacher) { %>
                    <li class="nav-item">
                        <a class="nav-link <%= "2".equals(menu) ? "active" : "" %>" href="DesignAnswerkeys.jsp">DESIGN</a>
                    </li>

                    <li class="nav-item">
                        <a class="nav-link <%= "3".equals(menu) ? "active" : "" %>" href="CreateAnswerkeys.jsp">CREATE ANSWER</a>
                    </li>

                    <li class="nav-item">
                        <a class="nav-link <%= "4".equals(menu) ? "active" : "" %>" href="StudentView.jsp">STUDENT</a>
                    </li>

                    <li class="nav-item">
                        <a class="nav-link <%= "5".equals(menu) ? "active" : "" %>" href="SubjectsView.jsp">SUBJECT</a>
                    </li>

                    <li class="nav-item">
                        <a class="nav-link <%= "7".equals(menu) ? "active" : "" %>" href="ScoreView.jsp">SCORE</a>
                    </li>
                <% } %>

                <!-- แสดงเฉพาะ Student -->
                <% if (isStudent) { %>
                    <li class="nav-item">
                        <a class="nav-link <%= "6".equals(menu) ? "active" : "" %>" href="StudentsPart.jsp">STUDENTSPART</a>
                    </li>
                <% } %>
            </ul>
        </div>
    </div>
</nav>

<style>
  .custom-navbar {
      background-color: #044c93 !important;
  }
  .custom-navbar .nav-link {
      color: rgba(255, 255, 255, 0.7) !important;
      border-bottom: 2px solid transparent;
      transition: all 0.2s ease-in-out;
  }
  .custom-navbar .nav-link:hover {
      color: #ffffff !important;
  }
  .custom-navbar .nav-link.active {
      color: #ffffff !important;
      font-weight: bold;
  }
</style>

<script src="https://code.jquery.com/jquery-3.4.1.min.js"></script>
<script src="./js/bootstrap.bundle.min.js"></script>