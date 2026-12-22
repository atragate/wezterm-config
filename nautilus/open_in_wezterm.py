"""Open local folders in the user's WezTerm AppImage."""
from gi.repository import GObject, Gio, Nautilus
import subprocess
from pathlib import Path

TERMINAL = str(Path.home() / '.local/bin/wezterm')

class OpenInWezTerm(GObject.GObject, Nautilus.MenuProvider):
    def _open(self, _item, path):
        subprocess.Popen([TERMINAL, 'start', '--new-tab', '--cwd', path], start_new_session=True)

    def _menu(self, info, name):
        path = Gio.File.new_for_uri(info.get_uri()).get_path()
        if path is None:
            return []
        if not info.is_directory():
            path = str(Path(path).parent)
        item = Nautilus.MenuItem(
            name=name,
            label='Open in Terminal (WezTerm)',
            tip='Open a terminal in this folder',
            icon='utilities-terminal',
        )
        item.connect('activate', self._open, path)
        return [item]

    def get_background_items(self, current_folder):
        return self._menu(current_folder, 'WezTerm::OpenBackground')

    def get_file_items(self, files):
        if len(files) != 1:
            return []
        return self._menu(files[0], 'WezTerm::OpenFolder')
