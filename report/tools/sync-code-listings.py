"""Подготовка точных фрагментов исходников Archeria для приложения А."""

import argparse
from pathlib import Path


REPORT = Path(__file__).resolve().parents[1]
SOURCE = Path(__file__).resolve().parents[3] / "platform" / "archeria-mvp"
DESTINATION = REPORT / "content" / "appendices" / "code"
FILES = {
    "archeria-architecture-1.1.0.json": (
        "backend/src/main/resources/schema/archeria-architecture-1.1.0.json",
        1, None,
    ),
    "VersionCopyService.java": (
        "backend/src/main/java/archeria/model/VersionCopyService.java",
        51, 184,
    ),
    "VersionSaveService.java": (
        "backend/src/main/java/archeria/projectapi/service/VersionSaveService.java",
        136, 244,
    ),
    "TeamGraphValidator.java": (
        "backend/src/main/java/archeria/model/TeamGraphValidator.java",
        47, 173,
    ),
    "CrossLinkValidator.java": (
        "backend/src/main/java/archeria/model/CrossLinkValidator.java",
        50, 129,
    ),
    "Validator.java": (
        "backend/src/main/java/archeria/validation/Validator.java",
        241, 380,
    ),
    "useAutosave.ts": (
        "frontend/src/screens/version-edit/useAutosave.ts",
        81, 233,
    ),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="Проверить совпадение фрагментов с исходниками без записи файлов.",
    )
    arguments = parser.parse_args()

    sources = {}
    for name, (relative, first, last) in FILES.items():
        path = SOURCE / relative
        if not path.is_file():
            raise SystemExit(f"Исходный файл не найден: {path}")
        data = path.read_bytes()
        data.decode("utf-8")
        lines = data.splitlines(keepends=True)
        if first < 1 or first > len(lines) or (last is not None and not first <= last <= len(lines)):
            raise SystemExit(f"Недопустимый диапазон строк: {name}")
        sources[name] = b"".join(lines[first - 1:last])

    if not arguments.check:
        DESTINATION.mkdir(parents=True, exist_ok=True)

    for name, data in sources.items():
        target = DESTINATION / name
        if arguments.check:
            if not target.is_file() or target.read_bytes() != data:
                raise SystemExit(f"Фрагмент не совпадает с исходником: {name}")
            print(f"Проверен файл: {name}")
        else:
            target.write_bytes(data)
            print(f"Подготовлен фрагмент: {name}")


if __name__ == "__main__":
    main()
