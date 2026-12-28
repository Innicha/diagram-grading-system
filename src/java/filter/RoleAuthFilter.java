package filter;

import java.io.IOException;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import javax.servlet.Filter;
import javax.servlet.FilterChain;
import javax.servlet.FilterConfig;
import javax.servlet.ServletException;
import javax.servlet.ServletRequest;
import javax.servlet.ServletResponse;
import javax.servlet.annotation.WebFilter;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebFilter("*.jsp")
public class RoleAuthFilter implements Filter {

// หน้าที่เข้าได้โดยไม่ต้อง Login
    private static final Set<String> PUBLIC_PAGES = new HashSet<String>(Arrays.asList(
        "index.jsp",
        "check_login.jsp",
        "change_password.jsp"
    ));

    // หน้าที่ Student เข้าได้ 
    private static final Set<String> STUDENT_ALLOWED = new HashSet<String>(Arrays.asList(
        "index.jsp",
        "check_login.jsp",
        "change_password.jsp",
        "StudentsPart.jsp",
        "Design_Flowchart.jsp",
        "Design_Pseudocode.jsp",
        "Design_ERdiagram.jsp",
        "Process_ERdiagram.jsp",
        "Process_Flowchart.jsp",
        "SaveSubmission_ERDiagram.jsp"
    ));

    @Override
    public void doFilter(ServletRequest req, ServletResponse res, FilterChain chain)
            throws IOException, ServletException {

        HttpServletRequest request = (HttpServletRequest) req;
        HttpServletResponse response = (HttpServletResponse) res;

        String uri = request.getRequestURI();
        String ctx = request.getContextPath();
        String path = uri.substring(ctx.length());
        String page = path.startsWith("/") ? path.substring(1) : path;

        HttpSession session = request.getSession(false);
        Object roleObj = (session != null) ? session.getAttribute("Role") : null;
        String role = (roleObj != null) ? roleObj.toString().trim().toLowerCase() : "";

        // กรณียังไม่ได้ Login
        if (role.isEmpty()) {
            if (PUBLIC_PAGES.contains(page)) {
                chain.doFilter(req, res);
            } else {
                response.sendRedirect(ctx + "/index.jsp");
            }
            return;
        }

        // กรณีเป็น Student
        if ("student".equals(role)) {
            if (STUDENT_ALLOWED.contains(page)) {
                chain.doFilter(req, res);
            } else {
                response.sendRedirect(ctx + "/StudentsPart.jsp");
            }
            return;
        }

        // กรณีเป็น Teacher (เข้าได้ทุกหน้ายกเว้น StudentsPart.jsp)
        if ("teacher".equals(role)) {
            if ("StudentsPart.jsp".equals(page)) {
                response.sendRedirect(ctx + "/SubjectsView.jsp");
            } else {
                chain.doFilter(req, res);
            }
            return;
        }

        // กรณี Role ไม่ถูกต้อง
        response.sendRedirect(ctx + "/index.jsp?error=1");
    }

    @Override
    public void init(FilterConfig filterConfig) {}

    @Override
    public void destroy() {}
}