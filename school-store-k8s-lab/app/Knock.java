import java.net.HttpURLConnection;
import java.net.URI;

/**
 * Knock - knocks on ONE web address and says if the door is OPEN or BLOCKED.
 *
 * The security lab uses it to test who can reach an app:
 *     java -cp /app Knock http://school-store.school:8080/
 *
 * It always prints exactly one line, so scripts can read the answer easily.
 */
public class Knock {

    public static void main(String[] args) {
        if (args.length != 1) {
            System.out.println("usage: java -cp /app Knock <web address>");
            return;
        }
        try {
            HttpURLConnection door =
                    (HttpURLConnection) URI.create(args[0]).toURL().openConnection();
            door.setConnectTimeout(3000);
            door.setReadTimeout(3000);
            int code = door.getResponseCode();
            if (code >= 200 && code < 300) {
                System.out.println("OPEN (answer " + code + ")");
            } else {
                System.out.println("BLOCKED (answer " + code + ")");
            }
        } catch (Exception problem) {
            String why = problem.getMessage() == null
                    ? problem.getClass().getSimpleName()
                    : problem.getMessage();
            System.out.println("BLOCKED (" + why + ")");
        }
    }
}
