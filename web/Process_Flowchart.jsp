<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="java.util.regex.*"%>
<%@page import="java.io.*"%>
<%@page import="java.nio.file.*"%>
<%@page import="java.util.concurrent.TimeUnit"%>
<%@page import="javax.tools.*"%>
<%@page import="db.DBConnection"%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@taglib tagdir="/WEB-INF/tags/" prefix="mytag" %>

<%!
    private static class JsonReader {
        private final String s;
        private int i = 0;
        JsonReader(String s) { this.s = s == null ? "" : s; }
        Object parse() {
            Object v = val(); ws();
            if (i != s.length()) throw new IllegalArgumentException("JSON มีข้อมูลส่วนเกิน");
            return v;
        }
        private void ws() { while (i < s.length() && Character.isWhitespace(s.charAt(i))) i++; }
        private Object val() {
            ws(); if (i >= s.length()) throw new IllegalArgumentException("JSON ว่าง");
            char c = s.charAt(i);
            if (c == '{') return obj();
            if (c == '[') return arr();
            if (c == '"') return str();
            if (c == 't' && s.startsWith("true", i)) { i += 4; return Boolean.TRUE; }
            if (c == 'f' && s.startsWith("false", i)) { i += 5; return Boolean.FALSE; }
            if (c == 'n' && s.startsWith("null", i)) { i += 4; return null; }
            int st = i;
            if (c == '-') i++;
            while (i < s.length() && Character.isDigit(s.charAt(i))) i++;
            if (i < s.length() && s.charAt(i) == '.') { i++; while (i < s.length() && Character.isDigit(s.charAt(i))) i++; }
            if (st == i) throw new IllegalArgumentException("JSON ไม่ถูกต้อง ตำแหน่ง " + i);
            String n = s.substring(st, i);
            return n.contains(".") ? Double.valueOf(n) : Long.valueOf(n);
        }
        private Map obj() {
            Map m = new LinkedHashMap(); i++; ws();
            if (i < s.length() && s.charAt(i) == '}') { i++; return m; }
            while (true) {
                ws(); if (i >= s.length() || s.charAt(i) != '"') throw new IllegalArgumentException("ต้องใช้ key แบบข้อความ");
                String k = str(); ws(); if (i >= s.length() || s.charAt(i++) != ':') throw new IllegalArgumentException("ขาด :");
                m.put(k, val()); ws();
                if (i < s.length() && s.charAt(i) == '}') { i++; return m; }
                if (i >= s.length() || s.charAt(i++) != ',') throw new IllegalArgumentException("ขาด ,");
            }
        }
        private List arr() {
            List a = new ArrayList(); i++; ws();
            if (i < s.length() && s.charAt(i) == ']') { i++; return a; }
            while (true) {
                a.add(val()); ws();
                if (i < s.length() && s.charAt(i) == ']') { i++; return a; }
                if (i >= s.length() || s.charAt(i++) != ',') throw new IllegalArgumentException("ขาด ,");
            }
        }
        private String str() {
            StringBuilder b = new StringBuilder(); i++;
            while (i < s.length()) {
                char c = s.charAt(i++);
                if (c == '"') return b.toString();
                if (c == '\\' && i < s.length()) {
                    char e = s.charAt(i++);
                    if (e == 'n') b.append('\n'); else if (e == 'r') b.append('\r');
                    else if (e == 't') b.append('\t'); else if (e == 'u' && i + 4 <= s.length()) {
                        b.append((char) Integer.parseInt(s.substring(i, i + 4), 16)); i += 4;
                    } else b.append(e);
                } else b.append(c);
            }
            throw new IllegalArgumentException("ข้อความ JSON ไม่ปิดเครื่องหมาย");
        }
    }

    private static String textOf(Object o) { return o == null ? "" : String.valueOf(o); }
    private static String escHtml(Object v) {
        return textOf(v).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
    }
    private static String cleanStmt(String raw, String regex) {
        return raw == null ? "" : raw.trim().replaceFirst("(?i)^\\s*(?:" + regex + ")\\s*:?\\s*", "").trim();
    }
    private static String stripParens(String s) {
        s = s.trim();
        if (s.startsWith("(") && s.endsWith(")")) {
            int depth = 0;
            for (int k = 0; k < s.length(); k++) {
                if (s.charAt(k) == '(') depth++;
                else if (s.charAt(k) == ')') depth--;
                if (depth == 0 && k < s.length() - 1) return s;
            }
            return s.substring(1, s.length() - 1).trim();
        }
        return s;
    }

    private static boolean isEndNode(Map n, String startId) {
        String id = textOf(n.get("id"));
        String type = textOf(n.get("type")).toLowerCase();
        String txt = textOf(n.get("text")).toLowerCase();
        return type.equals("end") || (!id.equals(startId) && type.equals("start") && txt.contains("end"));
    }

    // ตรวจสอบ Logic โครงสร้าง Flowchart ข้อ 1-3 (ยังไม่หักคะแนน)
    private static List analyzeFlowchartLogic(String json) {
        List errors = new ArrayList();
        try {
            Object rootObj = new JsonReader(json).parse();
            if (!(rootObj instanceof Map)) {
                errors.add("รูปแบบข้อมูล Flowchart JSON ไม่ถูกต้อง");
                return errors;
            }
            Map root = (Map) rootObj;
            Object no = root.get("nodes"), eo = root.get("edges");
            if (!(no instanceof List) || ((List) no).isEmpty()) {
                errors.add("ไม่พบสัญลักษณ์ใดๆ ในผังงาน");
                return errors;
            }

            List nodes = (List) no;
            List edges = (eo instanceof List) ? (List) eo : new ArrayList();
            Map byId = new HashMap();
            String startId = null;
            boolean hasEndNode = false;

            for (int k = 0; k < nodes.size(); k++) {
                Map n = (Map) nodes.get(k);
                String id = textOf(n.get("id"));
                byId.put(id, n);
                if ("start".equalsIgnoreCase(textOf(n.get("type")))) {
                    if (startId == null || textOf(n.get("text")).toLowerCase().contains("start")) startId = id;
                }
            }

            if (startId == null) {
                errors.add("ไม่พบจุดเริ่มต้น (Start)");
                return errors;
            }

            for (int k = 0; k < nodes.size(); k++) {
                if (isEndNode((Map) nodes.get(k), startId)) { hasEndNode = true; break; }
            }

            // ข้อ 1: ตรวจสอบโหนดลอย / เดินไปไม่ถึง
            Set reachable = new HashSet();
            List q = new ArrayList();
            q.add(startId);
            int idx = 0;
            while (idx < q.size()) {
                String cur = (String) q.get(idx++);
                if (!reachable.add(cur)) continue;
                for (int k = 0; k < edges.size(); k++) {
                    Map e = (Map) edges.get(k);
                    if (cur.equals(textOf(e.get("from")))) {
                        String to = textOf(e.get("to"));
                        if (!to.isEmpty() && byId.containsKey(to)) q.add(to);
                    }
                }
            }

            for (int k = 0; k < nodes.size(); k++) {
                Map n = (Map) nodes.get(k);
                String id = textOf(n.get("id"));
                if (!reachable.contains(id)) {
                    String label = textOf(n.get("text")).trim();
                    if (label.isEmpty()) label = textOf(n.get("type"));
                    errors.add("สัญลักษณ์ \"" + label + "\" ไม่ได้เชื่อมต่อจาก Start");
                }
            }

            // ข้อ 2: ตรวจสอบเส้นทางไม่จบที่ End
            if (!hasEndNode) {
                errors.add("ไม่พบสัญลักษณ์ End ในผังงาน");
            }
            for (int k = 0; k < nodes.size(); k++) {
                Map n = (Map) nodes.get(k);
                String id = textOf(n.get("id"));
                if (!reachable.contains(id) || isEndNode(n, startId)) continue;

                int outCount = 0;
                for (int m = 0; m < edges.size(); m++) {
                    Map e = (Map) edges.get(m);
                    if (id.equals(textOf(e.get("from"))) && byId.containsKey(textOf(e.get("to")))) outCount++;
                }
                if (outCount == 0) {
                    String label = textOf(n.get("text")).trim();
                    if (label.isEmpty()) label = textOf(n.get("type"));
                    errors.add("สัญลักษณ์ \"" + label + "\" ไม่มีเส้นลูกศรลากไปต่อ");
                }
            }

            // ข้อ 3: ตรวจสอบกล่องเงื่อนไขมีทางออกไม่ครบ
            for (int k = 0; k < nodes.size(); k++) {
                Map n = (Map) nodes.get(k);
                String id = textOf(n.get("id"));
                if (!reachable.contains(id)) continue;
                if ("decision".equalsIgnoreCase(textOf(n.get("type")))) {
                    boolean hasYes = false, hasNo = false;
                    int validOut = 0;
                    for (int m = 0; m < edges.size(); m++) {
                        Map e = (Map) edges.get(m);
                        if (id.equals(textOf(e.get("from"))) && byId.containsKey(textOf(e.get("to")))) {
                            validOut++;
                            String lbl = (textOf(e.get("label")) + " " + textOf(e.get("type"))).toLowerCase();
                            if (lbl.contains("yes") || lbl.contains("true") || lbl.contains("ใช่")) hasYes = true;
                            else if (lbl.contains("no") || lbl.contains("false") || lbl.contains("ไม่")) hasNo = true;
                        }
                    }
                    if (validOut < 2 || !hasYes || !hasNo) {
                        String label = textOf(n.get("text")).trim();
                        errors.add("กล่องเงื่อนไข \"" + label + "\" ต้องมีเส้นออกทั้งทาง Yes และ No ครบ 2 ทาง");
                    }
                }
            }
        } catch (Exception ex) {
            errors.add("ไม่สามารถวิเคราะห์โครงสร้างผังงานได้: " + ex.getMessage());
        }
        return errors;
    }

    private static void appendPseudo(StringBuilder sb, String indent, String type, String raw) {
        String t = type == null ? "" : type.toLowerCase(), r = raw == null ? "" : raw.trim();
        if (t.equals("input")) sb.append(indent).append("input ").append(cleanStmt(r, "input|read|enter|รับค่า|รับข้อมูล")).append("\n");
        else if (t.equals("process")) sb.append(indent).append(cleanStmt(r, "process")).append("\n");
        else if (t.equals("display")) sb.append(indent).append("print ").append(cleanStmt(r, "display|output|print|show|แสดงผล|แสดง")).append("\n");
    }

    private static String findNext(List edges, String fromId) {
        for (int k = 0; k < edges.size(); k++) {
            Map e = (Map) edges.get(k);
            if (fromId.equals(textOf(e.get("from")))) return textOf(e.get("to"));
        }
        return null;
    }

    private static boolean canReach(String startId, String targetId, List edges, Set blocked) {
        if (startId == null || targetId == null) return false;
        Set vis = new HashSet();
        List q = new ArrayList();
        q.add(startId);
        int idx = 0;
        while (idx < q.size()) {
            String cur = (String) q.get(idx++);
            if (cur.equals(targetId)) return true;
            if (blocked.contains(cur) || !vis.add(cur)) continue;
            for (int k = 0; k < edges.size(); k++) {
                Map e = (Map) edges.get(k);
                if (cur.equals(textOf(e.get("from")))) {
                    String nxt = textOf(e.get("to"));
                    if (!nxt.isEmpty()) q.add(nxt);
                }
            }
        }
        return false;
    }

    private static String findMergeNode(String yesId, String noId, List edges, Set stopSet) {
        if (yesId == null || noId == null) return null;
        Set yesReach = new HashSet();
        List q = new ArrayList();
        q.add(yesId);
        int idx = 0;
        while (idx < q.size()) {
            String cur = (String) q.get(idx++);
            if (stopSet.contains(cur) || !yesReach.add(cur)) continue;
            for (int k = 0; k < edges.size(); k++) {
                Map e = (Map) edges.get(k);
                if (cur.equals(textOf(e.get("from")))) q.add(textOf(e.get("to")));
            }
        }
        Set noVis = new HashSet();
        q.clear();
        q.add(noId);
        idx = 0;
        while (idx < q.size()) {
            String cur = (String) q.get(idx++);
            if (yesReach.contains(cur)) return cur;
            if (stopSet.contains(cur) || !noVis.add(cur)) continue;
            for (int k = 0; k < edges.size(); k++) {
                Map e = (Map) edges.get(k);
                if (cur.equals(textOf(e.get("from")))) q.add(textOf(e.get("to")));
            }
        }
        return null;
    }

    private static void traverseGraph(String curId, String startId, Map byId, List edges, Set stopSet, String indent, StringBuilder pseudo, int depth) {
        if (depth > 25) return;
        Set visited = new HashSet();
        String cur = curId;
        int guard = 0;

        while (cur != null && !stopSet.contains(cur) && guard++ < 300 && visited.add(cur)) {
            Map n = (Map) byId.get(cur);
            if (n == null) break;
            String type = textOf(n.get("type")).toLowerCase();
            String raw = textOf(n.get("text")).trim();

            if (!cur.equals(startId) && type.equals("start") && raw.toLowerCase().contains("end")) break;

            if (type.equals("decision")) {
                String yesId = null, noId = null;
                for (int k = 0; k < edges.size(); k++) {
                    Map e = (Map) edges.get(k);
                    if (cur.equals(textOf(e.get("from")))) {
                        String lbl = (textOf(e.get("label")) + " " + textOf(e.get("type"))).toLowerCase();
                        if (lbl.contains("yes") || lbl.contains("true") || lbl.contains("ใช่")) yesId = textOf(e.get("to"));
                        else if (noId == null) noId = textOf(e.get("to"));
                    }
                }

                boolean isLoop = canReach(yesId, cur, edges, stopSet);
                String cond = cleanStmt(raw, "decision");

                if (isLoop) {
                    pseudo.append(indent).append("while (").append(cond).append(")\n");
                    Set loopStop = new HashSet(stopSet);
                    loopStop.add(cur);
                    if (noId != null) loopStop.add(noId);

                    traverseGraph(yesId, startId, byId, edges, loopStop, indent + "    ", pseudo, depth + 1);
                    pseudo.append(indent).append("endwhile\n");
                    cur = noId;
                } else {
                    String mergeId = findMergeNode(yesId, noId, edges, stopSet);
                    pseudo.append(indent).append("if (").append(cond).append(") then\n");

                    Set branchStop = new HashSet(stopSet);
                    if (mergeId != null) branchStop.add(mergeId);

                    traverseGraph(yesId, startId, byId, edges, branchStop, indent + "    ", pseudo, depth + 1);

                    if (noId != null && !noId.equals(mergeId) && !stopSet.contains(noId)) {
                        pseudo.append(indent).append("else\n");
                        traverseGraph(noId, startId, byId, edges, branchStop, indent + "    ", pseudo, depth + 1);
                    }
                    pseudo.append(indent).append("endif\n");
                    cur = mergeId;
                }
            } else {
                appendPseudo(pseudo, indent, type, raw);
                cur = findNext(edges, cur);
            }
        }
    }

    private static String convertFlowchartToPseudocode(String json) {
        Object rootObj = new JsonReader(json).parse();
        if (!(rootObj instanceof Map)) throw new IllegalArgumentException("Flowchart JSON ไม่ถูกต้อง");
        Map root = (Map) rootObj;
        Object no = root.get("nodes"), eo = root.get("edges");
        if (!(no instanceof List) || ((List) no).isEmpty()) return "Begin\nEnd";

        List nodes = (List) no;
        List edges = (eo instanceof List) ? (List) eo : new ArrayList();
        Map byId = new HashMap();
        String startId = null;

        for (int k = 0; k < nodes.size(); k++) {
            Map n = (Map) nodes.get(k);
            String id = textOf(n.get("id"));
            byId.put(id, n);
            if ("start".equalsIgnoreCase(textOf(n.get("type")))) {
                if (startId == null || textOf(n.get("text")).toLowerCase().contains("start")) startId = id;
            }
        }
        if (startId == null) return "Begin\nEnd";

        StringBuilder pseudo = new StringBuilder("Begin\n");
        traverseGraph(startId, startId, byId, edges, new HashSet(), "    ", pseudo, 0);
        return pseudo.append("End").toString();
    }

    private static String transpilePseudocodeToJava(String pseudo) {
        StringBuilder sb = new StringBuilder();
        sb.append("import java.util.Scanner;\n\npublic class StudentSolution {\n");
        sb.append("    public static void main(String[] args) {\n");
        sb.append("        Scanner sc = new Scanner(System.in);\n        int loopCount = 0;\n");

        Set vars = new HashSet();
        String[] lines = (pseudo == null ? "" : pseudo).split("\\r?\\n");
        String indent = "        ";

        for (int k = 0; k < lines.length; k++) {
            String l = lines[k].trim();
            if (l.isEmpty() || l.equalsIgnoreCase("begin") || l.equalsIgnoreCase("end")) continue;
            String low = l.toLowerCase();

            if (low.startsWith("input ") || low.startsWith("read ") || low.startsWith("enter ")) {
                String[] parts = l.replaceFirst("(?i)^(input|read|enter)\\s+", "").split("[,/]");
                for (int p = 0; p < parts.length; p++) {
                    String v = parts[p].replaceAll("[^A-Za-z0-9_]", "").trim();
                    if (!v.isEmpty()) sb.append(indent).append(vars.add(v) ? "double " : "").append(v).append(" = sc.nextDouble();\n");
                }
            } else if (low.startsWith("print ") || low.startsWith("output ") || low.startsWith("display ")) {
                String exp = l.replaceFirst("(?i)^(print|output|display)\\s+", "").trim();
                if (exp.matches("^\"[^\"]*%[^\"]*\"\\s*,\\s*.+$")) {
                    sb.append(indent).append("System.out.println(String.format(").append(exp).append("));\n");
                } else {
                    sb.append(indent).append("System.out.println(").append(formatPrint(exp)).append(");\n");
                }
            } else if (low.startsWith("if ") || low.startsWith("if(")) {
                String cond = stripParens(l.replaceFirst("(?i)^if\\s*", "").replaceAll("(?i)\\s*then\\s*$", "").replaceAll("\\s*\\{\\s*$", ""));
                sb.append(indent).append("if (").append(cond).append(") {\n");
                indent += "    ";
            } else if (low.equals("else")) {
                if (indent.length() >= 12) indent = indent.substring(4);
                sb.append(indent).append("} else {\n");
                indent += "    ";
            } else if (low.equals("endif") || low.equals("endwhile") || low.equals("endfor")) {
                if (indent.length() >= 12) indent = indent.substring(4);
                sb.append(indent).append("}\n");
            } else if (low.startsWith("while ") || low.startsWith("while(")) {
                String cond = stripParens(l.replaceFirst("(?i)^while\\s*", "").replaceAll("\\s*\\{\\s*$", ""));
                sb.append(indent).append("while (").append(cond).append(") {\n");
                indent += "    ";
                sb.append(indent).append("if (++loopCount > 1000) throw new RuntimeException(\"Infinite Loop Detected\");\n");
            } else if (low.startsWith("for ") || low.startsWith("for(")) {
                String body = stripParens(l.replaceFirst("(?i)^for\\s*", "").replaceAll("(?i)\\s*do\\s*$", "").replaceAll("\\s*\\{\\s*$", ""));
                Matcher fm = Pattern.compile("(?i)^([A-Za-z_][A-Za-z0-9_]*)\\s*(?:=|<-|:=)\\s*(.+?)\\s+to\\s+(.+?)(?:\\s+step\\s+(.+))?$").matcher(body);
                if (fm.matches()) {
                    String v = fm.group(1).trim();
                    String startVal = fm.group(2).trim();
                    String endVal = fm.group(3).trim();
                    String stepVal = fm.group(4) != null ? fm.group(4).trim() : "1";
                    String decl = vars.add(v) ? "double " : "";
                    String cmp = stepVal.startsWith("-") ? " >= " : " <= ";
                    sb.append(indent).append("for (").append(decl).append(v).append(" = ").append(startVal)
                      .append("; ").append(v).append(cmp).append(endVal)
                      .append("; ").append(v).append(" += (").append(stepVal).append(")) {\n");
                } else {
                    sb.append(indent).append("for (").append(body).append(") {\n");
                }
                indent += "    ";
                sb.append(indent).append("if (++loopCount > 1000) throw new RuntimeException(\"Infinite Loop Detected\");\n");
            } else {
                Matcher am = Pattern.compile("^([A-Za-z_][A-Za-z0-9_]*)\\s*(?:=|<-|:=)\\s*(.+)$").matcher(l);
                if (am.matches()) {
                    String v = am.group(1), expr = am.group(2).replaceAll(";$", "").trim();
                    sb.append(indent).append(vars.add(v) ? "double " : "").append(v).append(" = ").append(expr).append(";\n");
                } else {
                    sb.append(indent).append(l.replaceAll(";$", "").trim()).append(";\n");
                }
            }
        }
        return sb.append("        sc.close();\n    }\n}").toString();
    }

    private static String formatPrint(String exp) {
        if (exp.startsWith("\"") && exp.endsWith("\"")) return exp;
        if (exp.startsWith("'") && exp.endsWith("'")) return "\"" + exp.substring(1, exp.length() - 1).replace("\"", "\\\"") + "\"";
        if (exp.startsWith("String.format") || exp.startsWith("String.valueOf")) return exp;
        return "(((" + exp + ") % 1 == 0) ? String.valueOf((long)(" + exp + ")) : String.valueOf(" + exp + "))";
    }

    private static String readStream(InputStream is) throws IOException {
        StringBuilder sb = new StringBuilder();
        try (BufferedReader br = new BufferedReader(new InputStreamReader(is, "UTF-8"))) {
            String line;
            while ((line = br.readLine()) != null) { if (sb.length() > 0) sb.append("\n"); sb.append(line); }
        }
        return sb.toString();
    }

    private static String executeJavaCode(String javaCode, String inputData) throws Exception {
        JavaCompiler compiler = ToolProvider.getSystemJavaCompiler();
        if (compiler == null) throw new IllegalStateException("เซิร์ฟเวอร์ต้องรันด้วย JDK เพื่อคอมไพล์ Java");

        Path tempDir = Files.createTempDirectory("dgs_java_");
        try {
            File src = new File(tempDir.toFile(), "StudentSolution.java");
            Files.write(src.toPath(), javaCode.getBytes("UTF-8"));

            ByteArrayOutputStream err = new ByteArrayOutputStream();
            if (compiler.run(null, null, err, src.getPath()) != 0) {
                throw new IllegalArgumentException("Compile Error: " + err.toString("UTF-8").trim());
            }

            Process p = new ProcessBuilder("java", "-cp", tempDir.toString(), "StudentSolution").start();
            try (OutputStream os = p.getOutputStream()) {
                os.write(((inputData == null ? "" : inputData.replaceAll("[,/]", " ").trim()) + "\n").getBytes("UTF-8"));
            }
            if (!p.waitFor(3, TimeUnit.SECONDS)) { p.destroyForcibly(); throw new IllegalArgumentException("Time Limit Exceeded (เกิน 3 วินาที)"); }

            String out = readStream(p.getInputStream()), stdErr = readStream(p.getErrorStream());
            if (p.exitValue() != 0) throw new IllegalArgumentException("Runtime Error: " + stdErr.trim());
            return out.trim();
        } finally {
            try (DirectoryStream ds = Files.newDirectoryStream(tempDir)) {
                for (Object f : ds) Files.deleteIfExists((Path) f);
            } catch (Exception ignored) {}
            try { Files.deleteIfExists(tempDir); } catch (Exception ignored) {}
        }
    }

    private static boolean sameOutput(String actual, String expected) {
        String a = actual == null ? "" : actual.replaceAll("\\s+", " ").trim();
        String e = expected == null ? "" : expected.replaceAll("\\s+", " ").trim();
        if (a.equals(e)) return true;
        try { return Double.compare(Double.parseDouble(a), Double.parseDouble(e)) == 0; } catch (Exception ignored) { return false; }
    }
%>

<%
    request.setCharacterEncoding("UTF-8");
    Object userIdObj = session.getAttribute("UserId"), roleObj = session.getAttribute("Role");
    if (userIdObj == null || roleObj == null || !"student".equalsIgnoreCase(roleObj.toString())) {
        response.sendRedirect("index.jsp?error=1");
        return;
    }

    String questionIdParam = request.getParameter("questionId");
    String flowchartData = request.getParameter("flowchartData");
    if (flowchartData == null || flowchartData.trim().isEmpty()) flowchartData = "{\"nodes\":[],\"edges\":[]}";
    boolean isJsonInput = flowchartData.trim().startsWith("{");
    String modeParam = request.getParameter("mode") != null && !request.getParameter("mode").trim().isEmpty() ? request.getParameter("mode").trim() : "student";

    int studentId = 0, questionId = 0, totalScore = 0, passedCount = 0;
    String fatalError = "", generatedPseudocode = "", displayJava = "";
    List testCases = new ArrayList(), caseResults = new ArrayList(), logicErrors = new ArrayList();

    try {
        studentId = Integer.parseInt(userIdObj.toString().trim());
        if (questionIdParam == null || !questionIdParam.trim().matches("\\d+")) throw new IllegalArgumentException("ไม่พบรหัสโจทย์");
        questionId = Integer.parseInt(questionIdParam.trim());
    } catch (Exception e) {
        fatalError = e.getMessage();
    }

    if (fatalError.isEmpty()) {
        try (Connection con = DBConnection.getConnection()) {
            if (con == null) throw new SQLException("เชื่อมต่อฐานข้อมูลไม่สำเร็จ");
            String authSql = "SELECT q.id FROM questions q JOIN users u ON u.id = ? WHERE q.id = ? AND q.status = 'ON' AND u.role = 'student' AND u.status = 'ON' AND u.sec IS NOT NULL AND FIND_IN_SET(CAST(u.sec AS CHAR), REPLACE(CAST(q.sec AS CHAR), ' ', '')) > 0";
            try (PreparedStatement ps = con.prepareStatement(authSql)) {
                ps.setInt(1, studentId); ps.setInt(2, questionId);
                try (ResultSet rs = ps.executeQuery()) { if (!rs.next()) fatalError = "ไม่มีสิทธิ์ทำโจทย์นี้"; }
            }
            if (fatalError.isEmpty()) {
                try (PreparedStatement ps = con.prepareStatement("SELECT case_no, input_data, expected_output, point FROM algorithm_test_cases WHERE question_id = ? ORDER BY case_no ASC")) {
                    ps.setInt(1, questionId);
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            Map tc = new HashMap();
                            tc.put("case_no", Integer.valueOf(rs.getInt("case_no")));
                            tc.put("input_data", rs.getString("input_data"));
                            tc.put("expected_output", rs.getString("expected_output"));
                            tc.put("point", Integer.valueOf(rs.getInt("point")));
                            testCases.add(tc);
                        }
                    }
                }
                if (testCases.isEmpty()) fatalError = "โจทย์นี้ยังไม่มี Test Case";
            }
        } catch (Throwable dbEx) {
            fatalError = "เกิดข้อผิดพลาดกับฐานข้อมูล: " + dbEx.getMessage();
        }
    }

    if (fatalError.isEmpty()) {
        if (isJsonInput) {
            logicErrors = analyzeFlowchartLogic(flowchartData);
        }

        try {
            generatedPseudocode = isJsonInput ? convertFlowchartToPseudocode(flowchartData) : flowchartData;
            displayJava = transpilePseudocodeToJava(generatedPseudocode);
        } catch (Throwable ex) {
            displayJava = "// แปลงรหัสผิดพลาด: " + ex.getMessage();
        }

        for (int k = 0; k < testCases.size(); k++) {
            Map tc = (Map) testCases.get(k), cr = new LinkedHashMap();
            cr.put("case_no", tc.get("case_no")); cr.put("input_data", tc.get("input_data"));
            cr.put("expected_output", tc.get("expected_output")); cr.put("point", tc.get("point"));
            String actual = "", err = "";
            boolean ok = false;
            try {
                actual = executeJavaCode(displayJava, String.valueOf(tc.get("input_data")));
                ok = sameOutput(actual, String.valueOf(tc.get("expected_output")));
            } catch (Throwable runEx) {
                err = runEx.getMessage() == null ? runEx.getClass().getSimpleName() : runEx.getMessage();
            }
            if (ok) { totalScore += ((Number) tc.get("point")).intValue(); passedCount++; }
            cr.put("actual_output", actual); cr.put("passed", Boolean.valueOf(ok)); cr.put("error", err);
            caseResults.add(cr);
        }

        try (Connection con = DBConnection.getConnection()) {
            if (con != null) {
                String saveSql = "INSERT INTO algorithm_submissions (question_id, student_id, answer_text, score, status) VALUES (?, ?, ?, ?, 'GRADED') ON DUPLICATE KEY UPDATE answer_text = VALUES(answer_text), score = VALUES(score), status = 'GRADED', submitted_at = CURRENT_TIMESTAMP";
                try (PreparedStatement ps = con.prepareStatement(saveSql)) {
                    ps.setInt(1, questionId); ps.setInt(2, studentId); ps.setString(3, flowchartData); ps.setInt(4, totalScore);
                    ps.executeUpdate();
                }
            }
        } catch (Throwable saveEx) {
            fatalError = "บันทึกคะแนนไม่สำเร็จ: " + saveEx.getMessage();
        }
    }
%>

<!DOCTYPE html>
<html lang="th">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ผลการตรวจคำตอบ</title>
    <link href="https://fonts.googleapis.com/css2?family=Anuphan:wght@300;400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <style>
        body { font-family: 'Anuphan', sans-serif; background-color: #f4f6f9; padding: 40px 20px; }
        .result-card { background: #fff; border-radius: 16px; box-shadow: 0 4px 20px rgba(0,0,0,0.05); border: 1px solid #dbe4f3; padding: 40px; max-width: 1000px; margin: 0 auto; }
        .code-display { width: 100%; height: 260px; font-family: 'Consolas', monospace; font-size: 13.5px; padding: 15px; border-radius: 8px; border: 1px solid #ced4da; background: #1e1e1e; color: #dcdcaa; white-space: pre; overflow-x: auto; }
        .java-display { color: #9cdcfe; }
    </style>
</head>
<body>
    <div class="result-card text-center">
        <% if (!fatalError.isEmpty()) { %>
            <div class="mb-4"><i class="bi bi-exclamation-triangle-fill text-danger" style="font-size: 4rem;"></i></div>
            <h2 class="fw-bold mb-3 text-danger">ไม่สามารถดำเนินการตรวจคำตอบได้</h2>
            <div class="alert alert-danger text-start mb-4"><%= escHtml(fatalError) %></div>
            <a href="StudentsPart.jsp<%= questionId > 0 ? "?id=" + questionId : "" %>" class="btn btn-primary px-4 py-2 shadow-sm"><i class="bi bi-list-task me-2"></i>กลับหน้าโจทย์</a>
        <% } else { %>
            <div class="mb-4"><i class="bi bi-check-circle-fill text-success" style="font-size: 4rem;"></i></div>
            <h2 class="fw-bold mb-4" style="color: #1e3a8a;">ตรวจคำตอบสำเร็จ!</h2>
            <div class="alert alert-primary text-start mb-4">
                <h5 class="fw-bold mb-2">ผลการตรวจ Test Case</h5>
                <div>ผ่าน <strong><%= passedCount %> / <%= testCases.size() %></strong> เคส</div>
                <div>คะแนนที่ได้ <strong><%= totalScore %></strong> คะแนน</div>
                <% if (isJsonInput) { %>
                    <div class="mt-2 fw-bold <%= logicErrors.isEmpty() ? "text-success" : "text-danger" %>">
                        <i class="bi <%= logicErrors.isEmpty() ? "bi-check-circle" : "bi-exclamation-circle" %> me-1"></i>
                        จุดผิด Logic ของ Flowchart: <%= logicErrors.size() %> จุด
                    </div>
                    <% if (!logicErrors.isEmpty()) { %>
                        <ul class="text-danger small mb-0 mt-1">
                            <% for (int k = 0; k < logicErrors.size(); k++) { %>
                                <li><%= escHtml(logicErrors.get(k)) %></li>
                            <% } %>
                        </ul>
                    <% } %>
                <% } %>
            </div>
            <div class="table-responsive mb-4 text-start">
                <table class="table table-bordered table-striped align-middle">
                    <thead class="table-dark"><tr><th>Case</th><th>Input</th><th>Expected Output</th><th>Actual Output</th><th>คะแนน</th><th>ผลตรวจ</th></tr></thead>
                    <tbody>
                    <% for (int k = 0; k < caseResults.size(); k++) { Map cr = (Map) caseResults.get(k); boolean ok = Boolean.TRUE.equals(cr.get("passed")); %>
                        <tr>
                            <td><%= escHtml(cr.get("case_no")) %></td>
                            <td><code><%= escHtml(cr.get("input_data")) %></code></td>
                            <td><code><%= escHtml(cr.get("expected_output")) %></code></td>
                            <td>
                                <code><%= escHtml(cr.get("actual_output")) %></code>
                                <% if (!String.valueOf(cr.get("error")).isEmpty()) { %><div class="small text-danger mt-1"><%= escHtml(cr.get("error")) %></div><% } %>
                            </td>
                            <td><%= ok ? escHtml(cr.get("point")) : "0" %> / <%= escHtml(cr.get("point")) %></td>
                            <td><span class="badge <%= ok ? "bg-success" : "bg-danger" %>"><%= ok ? "ผ่าน" : "ไม่ผ่าน" %></span></td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>
            <div class="row text-start mb-4">
                <div class="col-md-6 mb-3 mb-md-0">
                    <label class="fw-bold text-dark mb-2"><i class="bi bi-code-square text-primary me-1"></i> 1. Pseudocode:</label>
                    <textarea class="code-display" readonly><%= escHtml(generatedPseudocode) %></textarea>
                </div>
                <div class="col-md-6">
                    <label class="fw-bold text-dark mb-2"><i class="bi bi-filetype-java text-danger me-1"></i> 2. Compiled Java:</label>
                    <textarea class="code-display java-display" readonly><%= escHtml(displayJava) %></textarea>
                </div>
            </div>
            <div class="d-flex justify-content-center gap-3 mt-4">
                <a href="<%= isJsonInput ? "Design_Flowchart.jsp" : "Design_Pseudocode.jsp" %>?questionId=<%= questionId %>&mode=<%= modeParam %>" class="btn btn-outline-primary px-4 py-2 shadow-sm">
                    <i class="bi <%= isJsonInput ? "bi-diagram-3" : "bi-code-square" %> me-2"></i>Return
                </a>
                <a href="StudentsPart.jsp?id=<%= questionId %>" class="btn btn-primary px-4 py-2 shadow-sm"><i class="bi bi-list-task me-2"></i>View Question</a>
            </div>
        <% } %>
    </div>
</body>
</html>
