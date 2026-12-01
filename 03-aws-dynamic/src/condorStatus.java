/*
 * 9장 연습문제 3 — condor_status 를 관리 툴에서 직접 실행한다.
 *
 * 교재의 awsTest.java 에 이 메서드를 추가하고,
 * 메뉴에 9번 항목을, switch 문에 case 9 를 추가했다.
 * (awsTest.java 본체는 교재 코드라 저장소에 넣지 않는다)
 *
 * 동작
 *   1. 메인 노드가 running 이 아니면 안내만 하고 끝낸다
 *   2. running 이면 퍼블릭 DNS 를 받아온다
 *   3. ProcessBuilder 로 ssh 접속해 condor_status 를 실행하고 출력을 그대로 보여준다
 */
public static void condorStatus() {
    final String MAIN_ID = "<메인 노드 인스턴스 ID>";
    final String KEY = System.getProperty("user.home") + "/<키 파일>.pem";
    try {
        com.amazonaws.services.ec2.AmazonEC2 client =
            com.amazonaws.services.ec2.AmazonEC2ClientBuilder.defaultClient();
        com.amazonaws.services.ec2.model.Instance main = client.describeInstances(
                new com.amazonaws.services.ec2.model.DescribeInstancesRequest()
                    .withInstanceIds(MAIN_ID))
            .getReservations().get(0).getInstances().get(0);

        String state = main.getState().getName();
        if (!state.equals("running")) {
            System.out.println("Main node is not running (state: " + state + ")");
            return;
        }

        String host = main.getPublicDnsName();
        System.out.println("Running condor_status on " + host + " ....");

        ProcessBuilder pb = new ProcessBuilder("ssh", "-i", KEY,
            "-o", "StrictHostKeyChecking=accept-new", "-o", "ConnectTimeout=10",
            "rocky@" + host, "condor_status");
        pb.redirectErrorStream(true);

        Process p = pb.start();
        java.io.BufferedReader br = new java.io.BufferedReader(
            new java.io.InputStreamReader(p.getInputStream()));
        String line;
        while ((line = br.readLine()) != null) System.out.println(line);
        if (p.waitFor() != 0) System.out.println("condor_status failed.");
    } catch (Exception e) {
        System.out.println("Exception: " + e.toString());
    }
}
