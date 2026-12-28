import QtQuick
import QtTest
import "../widgets/wirekurosastak.dock/contents/ui"

// When is the network icon hidden? Run: QT_QPA_PLATFORM=offscreen qmltestrunner-qt6 -input test/tst_network.qml
TestCase {
    name: "NetworkIcon"

    QtObject { id: fake; property string icon; property int status: 0 }
    NetworkIcon { id: rule }

    function test_names_data() {
        return [
            {tag: "network-wired-activated-symbolic", hidden: true},
            {tag: "network-wired-activated", hidden: true},
            {tag: "network-wired-activated-locked-symbolic", hidden: true},      // cable with a VPN
            {tag: "network-wired-activated-limited-symbolic", hidden: false},    // cable, but no internet
            {tag: "network-wired-symbolic", hidden: false},                      // connecting
            {tag: "network-wired-disconnected-symbolic", hidden: false},
            {tag: "network-unavailable-symbolic", hidden: false},
            {tag: "network-flightmode-on-symbolic", hidden: false},
            {tag: "network-wireless-100-symbolic", hidden: false},
            {tag: "network-wireless-60-locked-symbolic", hidden: false},
            {tag: "network-mobile-80-lte-symbolic", hidden: false},
            {tag: "", hidden: false},
        ];
    }

    function test_names(data) {
        compare(rule.isCable(data.tag), data.hidden);
    }

    // The icon follows the network, and comes back when the rule is switched off
    function test_follows() {
        const passive = 1, shown = 0;
        fake.icon = "network-wired-activated-symbolic";
        rule.applet = fake;
        compare(fake.status, passive);
        fake.icon = "network-wireless-100-symbolic";
        compare(fake.status, shown);
        fake.icon = "network-wired-activated-symbolic";
        compare(fake.status, passive);
        rule.enabled = false;
        compare(fake.status, shown);
        rule.enabled = true;
        compare(fake.status, passive);
        rule.applet = null;
    }
}
