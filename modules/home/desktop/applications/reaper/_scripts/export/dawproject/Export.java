import de.mossgrabers.projectconverter.INotifier;
import de.mossgrabers.projectconverter.format.reaper.ReaperDetector;
import de.mossgrabers.projectconverter.format.dawproject.DawProjectCreator;
import java.io.File;

public class Export implements INotifier {
    public static void main(String[] args) throws Exception {
        var log = new Export();
        try (var project = new ReaperDetector(log).read(new File(args[0]))) {
            new DawProjectCreator(log).write(project, new File(args[1]));
        }
    }

    public void log(String id, String... data) {}
    public void logError(String id, String... data) {
        System.err.println(id + " " + String.join(" ", data));
    }
    public void logError(String id, Throwable error) { error.printStackTrace(); }
    public void logError(Throwable error) { error.printStackTrace(); }
    public void updateButtonStates(boolean canClose) {}
    public boolean isCancelled() { return false; }
}
