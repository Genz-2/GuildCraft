import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('export_reader', ROOT / 'tools' / 'export_savedvariables.py')
reader = importlib.util.module_from_spec(spec)
spec.loader.exec_module(reader)


class ExportReaderTests(unittest.TestCase):
    def read(self, data):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / 'GuildCraft.lua'
            path.write_bytes(data)
            return reader.read_export(path)

    def test_json_quotes_backslashes_unicode_and_unrelated_lua(self):
        snapshot = {'schemaVersion': 1, 'guild': 'Æg "Guild"', 'members': [], 'test': 'line\nslash\\'}
        payload = json.dumps(snapshot, ensure_ascii=False).encode('utf-8')
        quoted = payload.replace(b'\\', b'\\\\').replace(b'"', b'\\"')
        result = self.read(b'GuildCraftDB = { unrelated = "data" }\nGuildCraftExportJSON = "' + quoted + b'"\nos.execute("never executed")\n')
        self.assertEqual(result, snapshot)

    def test_lua_decimal_byte_escapes(self):
        result = self.read(b'GuildCraftExportJSON = \'{"schemaVersion":1,"guild":"\\195\\166","members":[]}\'')
        self.assertEqual(result['guild'], 'æ')

    def test_missing_truncated_and_unsupported_schema_rejected(self):
        for data in (b'GuildCraftDB = {}', b'GuildCraftExportJSON = "incomplete',
                     b'GuildCraftExportJSON = \'{"schemaVersion":9,"members":[]}\'',
                     b'GuildCraftExportJSON = "\\999"'):
            with self.assertRaises(ValueError):
                self.read(data)


if __name__ == '__main__':
    unittest.main(verbosity=2)
