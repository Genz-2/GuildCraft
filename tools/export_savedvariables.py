"""Extract GuildCraft's JSON export from SavedVariables without executing Lua."""
import argparse
import json
from pathlib import Path
import re


def read_export(path):
    data = Path(path).read_bytes()
    match = re.search(rb'^\s*GuildCraftExportJSON\s*=\s*', data, re.MULTILINE)
    if not match or match.end() >= len(data) or data[match.end()] not in (34, 39):
        raise ValueError('No quoted GuildCraftExportJSON found. Use /gc export, then /reload or logout.')
    index = match.end()
    quote = data[index]
    index += 1
    value = bytearray()
    escapes = {ord('a'): 7, ord('b'): 8, ord('f'): 12, ord('n'): 10,
               ord('r'): 13, ord('t'): 9, ord('v'): 11}
    while index < len(data):
        char = data[index]
        index += 1
        if char == quote:
            break
        if char != 92:
            value.append(char)
            continue
        if index >= len(data):
            raise ValueError('Incomplete Lua string escape.')
        char = data[index]
        index += 1
        if 48 <= char <= 57:
            digits = bytearray([char])
            while len(digits) < 3 and index < len(data) and 48 <= data[index] <= 57:
                digits.append(data[index])
                index += 1
            number = int(digits)
            if number > 255:
                raise ValueError('Invalid Lua decimal escape.')
            value.append(number)
        elif char in escapes:
            value.append(escapes[char])
        elif char in (10, 13):
            if char == 13 and index < len(data) and data[index] == 10:
                index += 1
            value.append(10)
        elif char in (34, 39, 92):
            value.append(char)
        else:
            raise ValueError('Unsupported Lua string escape.')
    else:
        raise ValueError('Unterminated GuildCraftExportJSON string.')
    result = json.loads(value.decode('utf-8'))
    if not isinstance(result, dict) or result.get('schemaVersion') != 1 or not isinstance(result.get('members'), list):
        raise ValueError('Unsupported GuildCraft export schema.')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('saved_variables', type=Path)
    parser.add_argument('--output', type=Path, help='Write JSON to this file; otherwise print it.')
    args = parser.parse_args()
    try:
        text = json.dumps(read_export(args.saved_variables), ensure_ascii=False, indent=2) + '\n'
    except (OSError, ValueError, UnicodeError) as error:
        parser.exit(1, str(error) + '\n')
    if args.output:
        args.output.write_text(text, encoding='utf-8')
    else:
        print(text, end='')


if __name__ == '__main__':
    main()
