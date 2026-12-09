import re
import sys
from pathlib import Path


SCHEMA = {
    "Household": {
        "___recordID": "REFERENCE QUERYABLE",
        "name": "STRING",
        "createdAt": "TIMESTAMP",
        "timeZoneIdentifier": "STRING",
        "adminResident": "REFERENCE",
    },
    "Resident": {
        "___recordID": "REFERENCE QUERYABLE",
        "accountRecordName": "STRING",
        "household": "REFERENCE QUERYABLE",
        "name": "STRING",
        "color": "STRING",
        "avatar": "STRING",
    },
    "Task": {
        "___recordID": "REFERENCE QUERYABLE",
        "title": "STRING",
        "iconKey": "STRING",
        "status": "STRING",
        "priority": "INT64",
        "repeatDays": "LIST<STRING>",
        "scheduledDate": "TIMESTAMP",
    },
    "Completion": {
        "___recordID": "REFERENCE QUERYABLE",
        "chore": "REFERENCE QUERYABLE",
        "occurrenceDate": "TIMESTAMP QUERYABLE SORTABLE",
        "completedAt": "TIMESTAMP QUERYABLE SORTABLE",
    },
}

INDEX_OPTIONS = {"QUERYABLE", "SORTABLE", "SEARCHABLE"}


def prepare(text):
    if not re.search(r"\bDEFINE\s+SCHEMA\b", text, re.IGNORECASE):
        raise ValueError("O arquivo de entrada não é um esquema exportado pelo cktool.")

    for record, fields in SCHEMA.items():
        pattern = (
            rf'\bRECORD\s+TYPE\s+(?:"{record}"|{record})'
            rf'\s*\(([^()]*)\)\s*;'
        )
        match = re.search(pattern, text, re.IGNORECASE)

        items = []
        if match:
            items = [
                item.strip()
                for item in match[1].split(",")
                if item.strip()
            ]

        for field, specification in fields.items():
            expected_type, *required_indexes = specification.split()

            for position, item in enumerate(items):
                field_match = re.fullmatch(
                    rf'(?:"{field}"|{field})\s+(.+)',
                    item,
                    re.DOTALL,
                )
                if not field_match:
                    continue

                definition = re.sub(
                    r"\s*<\s*([A-Z]+)\s*>",
                    r"<\1>",
                    field_match[1].upper(),
                ).split()

                actual_type = [
                    token for token in definition
                    if token not in INDEX_OPTIONS
                ]

                # CloudKit can infer NUMBER when a development build first
                # writes an NSNumber. Leaf stores priority as a Boolean number.
                if field == "priority" and actual_type == ["NUMBER"]:
                    items[position] = re.sub(
                        r"\bNUMBER\b",
                        "NUMBER PREFERRED AS INT64",
                        item,
                        count=1,
                        flags=re.IGNORECASE,
                    )
                elif actual_type != [expected_type]:
                    compatible_number = (
                        expected_type == "INT64"
                        and actual_type == ["NUMBER", "PREFERRED", "AS", "INT64"]
                    )
                    if not compatible_number:
                        raise ValueError(
                            f"{record}.{field}: tipo incompatível no container. "
                            f"Encontrado: {field_match[1]}. "
                            f"Esperado pelo Leaf: {expected_type}."
                        )

                for index in required_indexes:
                    if index not in definition:
                        items[position] += " " + index

                break
            else:
                items.insert(0, f'"{field}" {specification}')

        body = "\n        " + ",\n        ".join(items) + "\n    "

        if match:
            text = text[:match.start(1)] + body + text[match.end(1):]
        else:
            text += f'\n    RECORD TYPE "{record}" ({body});\n'

    return text


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Uso: python3 prepare_schema.py entrada.ckdb saida.ckdb")

    source, target = map(Path, sys.argv[1:])

    try:
        prepared = prepare(source.read_text(encoding="utf-8"))
        target.write_text(prepared, encoding="utf-8")
    except (OSError, ValueError) as error:
        sys.exit(str(error))
