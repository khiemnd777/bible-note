"""Đối chiếu bảng BN-TEAM với agent của dự án và danh mục Codex cục bộ."""

import argparse
import json
from pathlib import Path
import re
import subprocess
import tomllib


ROOT = Path(__file__).resolve().parents[1]
ROLES = {
    "bn-ba", "bn-architect", "bn-coder", "bn-tester",
    "bn-ui-tester", "bn-reviewer", "bn-security-reviewer",
}


def codex_debug(*args):
    result = subprocess.run(
        ["codex", "debug", *args], cwd=ROOT, capture_output=True, text=True,
        timeout=45, check=True,
    )
    return json.loads(result.stdout)


def check_roles():
    for name in sorted(ROLES):
        path = ROOT / ".codex" / "agents" / f"{name}.toml"
        agent = tomllib.loads(path.read_text(encoding="utf-8"))
        if agent.get("name") != name or not all(
            agent.get(key, "").strip() for key in ("description", "developer_instructions")
        ):
            raise ValueError(f"{path.name} thiếu hoặc sai thông tin vai trò")
        if {"model", "model_reasoning_effort"} & agent.keys():
            raise ValueError(f"{path.name} ghi đè lựa chọn theo độ khó")


def check_matrix(guide):
    catalog = {
        model["slug"]: {level["effort"] for level in model["supported_reasoning_levels"]}
        for model in codex_debug("models", "--bundled")["models"]
    }
    aliases = dict(re.findall(r"([A-Za-z]+) = `(gpt-[\w.-]+)`", guide))
    seen = set()
    for row in guide.splitlines():
        if not row.startswith("| bn-"):
            continue
        role, *cells = [cell.strip() for cell in row.strip("|").split("|")]
        if role in seen or len(cells) != 3:
            raise ValueError(f"Dòng trùng hoặc sai số mức cho {role}")
        seen.add(role)
        for cell in cells:
            alias, _, effort = cell.partition("/")
            if effort not in catalog.get(aliases.get(alias), set()):
                raise ValueError(f"{role} dùng cấu hình chưa xác minh {cell!r}")
    if seen != ROLES:
        raise ValueError(f"Vai trò lệch bảng phân công {sorted(seen ^ ROLES)}")
    print(f"PASS · {len(seen)} vai trò · {3 * len(seen)} cặp model/effort theo bảng")


def check_discovery(guide):
    # Không in hoặc lưu prompt vì có thể chứa hướng dẫn riêng ngoài dự án.
    items = codex_debug("prompt-input", "Kiểm tra cấu hình dự án.")
    if not any(
        guide.strip() in block.get("text", "")
        for item in items if item.get("role") == "user"
        for block in item.get("content", []) if isinstance(block, dict)
    ):
        raise ValueError("Codex chưa nạp đủ AGENTS.md của dự án")
    tools = json.dumps([item for item in items if item.get("type") == "additional_tools"])
    missing = {name for name in ROLES | {"spawn_agent", "agent_type", "model",
                                        "reasoning_effort", "fork_turns"} if name not in tools}
    if missing:
        raise ValueError(f"Thiếu vai trò hoặc tham số trong công cụ Codex {sorted(missing)}")
    print("PASS · Codex đã nạp AGENTS.md và công cụ giao việc có đủ vai trò")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--discovery", action="store_true", help="Kiểm tra prompt phiên mới")
    args = parser.parse_args()
    try:
        instructions = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
        check_roles()
        check_matrix(instructions)
        if args.discovery:
            check_discovery(instructions)
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        raise SystemExit(f"FAIL · {error}") from error
