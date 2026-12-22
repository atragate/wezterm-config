import Gio from 'gi://Gio';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

const IFACE = `<node><interface name="local.RaiseWezTerm">
  <method name="Raise"><arg type="b" direction="out" name="found"/></method>
</interface></node>`;

export default class RaiseWezTerm extends Extension {
    enable() {
        this._bus = Gio.DBusExportedObject.wrapJSObject(IFACE, this);
        this._bus.export(Gio.DBus.session, '/local/RaiseWezTerm');
    }

    disable() {
        this._bus.unexport();
        this._bus = null;
    }

    // Activate the most recently used WezTerm window.
    Raise() {
        const [window] = global.get_window_actors()
            .map(actor => actor.meta_window)
            .filter(w => w.get_wm_class() === 'org.wezfurlong.wezterm')
            .sort((a, b) => b.get_user_time() - a.get_user_time());
        if (window)
            Main.activateWindow(window);
        return !!window;
    }
}
