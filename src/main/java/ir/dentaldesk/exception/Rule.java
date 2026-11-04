package ir.dentaldesk.exception;

public class Rule {

    public static void check(boolean condition, String message) {
        if (condition) {
            throw new BusinessException(message);
        }
    }

}
