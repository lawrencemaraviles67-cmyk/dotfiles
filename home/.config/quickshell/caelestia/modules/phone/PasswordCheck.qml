// Checks the login password with the system, the same way Caelestia's lock does
import QtQuick
import Quickshell
import Quickshell.Services.Pam

Item {
    id: root

    property string secret
    property string message
    readonly property bool busy: pam.active

    signal passed
    signal failed

    function submit(password: string): void {
        if (pam.active || !password)
            return;
        secret = password;
        message = "";
        if (!pam.start()) {
            secret = "";
            message = "Can't check the password";
            failed();
        }
    }

    PamContext {
        id: pam

        config: "passwd"
        configDirectory: Quickshell.shellPath("assets/pam.d")

        onMessageChanged: {
            if (message.startsWith("The account is locked"))
                root.message = message;
        }

        onResponseRequiredChanged: {
            if (!responseRequired)
                return;
            respond(root.secret);
            root.secret = "";
        }

        onCompleted: result => {
            root.secret = "";
            if (result === PamResult.Success) {
                root.passed();
                return;
            }
            if (!root.message)
                root.message = result === PamResult.Failed ? "Wrong password" : "Can't check the password";
            root.failed();
        }
    }
}
