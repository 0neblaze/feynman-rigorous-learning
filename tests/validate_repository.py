#!/usr/bin/env python3
"""Fail-closed static validation for the release repository."""

from __future__ import annotations

import re
import stat
import sys
from pathlib import Path
from urllib.parse import unquote

import yaml


ROOT = Path(__file__).resolve().parents[1]
SKILL = ROOT / "skills" / "feynman-rigorous-learning"
CORE_MARKDOWN = [
    SKILL / "SKILL.md",
    *sorted((SKILL / "prompts").glob("*.md")),
    *sorted((SKILL / "references").glob("*.md")),
    *sorted((SKILL / "examples").glob("*.md")),
]
EXPECTED_SKILL_FILES = {
    "LICENSE",
    "SKILL.md",
    "agents/openai.yaml",
    "examples/usage-examples.md",
    "prompts/01-intuition-builder.md",
    "prompts/02-feynman-interrogator.md",
    "prompts/03-formal-reconstruction.md",
    "prompts/04-mastery-transfer-examiner.md",
    "references/exercise-deep-analysis-mode.md",
    "references/lesson-deep-dive-mode.md",
    "references/mind-map-and-synthesis.md",
}
SKIP_FIELDS = {
    "record_id",
    "authorized_by",
    "authorization_quote",
    "authorized_at",
    "authorized_scope",
    "skipped_steps",
    "reason",
    "coverage_impact",
    "understanding_impact",
    "mastery_impact",
    "validation_impact",
    "residual_risks",
    "recovery_plan",
    "status",
    "evidence",
}


def fail(message: str) -> None:
    raise AssertionError(message)


def read_text(path: Path) -> str:
    try:
        data = path.read_bytes()
        if b"\x00" in data:
            fail(f"NUL byte found: {path.relative_to(ROOT)}")
        return data.decode("utf-8")
    except UnicodeDecodeError as exc:
        fail(f"Non-UTF-8 file: {path.relative_to(ROOT)}: {exc}")


def parse_frontmatter(path: Path) -> tuple[dict[str, object], str]:
    text = read_text(path)
    match = re.match(r"\A---\n(.*?)\n---\n(.*)\Z", text, re.DOTALL)
    if not match:
        fail(f"Invalid or missing YAML frontmatter: {path.relative_to(ROOT)}")
    metadata = yaml.safe_load(match.group(1))
    if not isinstance(metadata, dict):
        fail("SKILL.md frontmatter must be a mapping")
    return metadata, match.group(2)


def github_slug(heading: str) -> str:
    heading = re.sub(r"<[^>]+>", "", heading).strip().lower()
    heading = re.sub(r"[`*_~]", "", heading)
    heading = re.sub(r"[^\w\- ]", "", heading, flags=re.UNICODE)
    heading = re.sub(r"\s+", "-", heading)
    return heading.strip("-")


def anchors_for(path: Path) -> set[str]:
    anchors: set[str] = set()
    seen: dict[str, int] = {}
    for line in read_text(path).splitlines():
        match = re.match(r"^#{1,6}\s+(.+?)\s*#*\s*$", line)
        if not match:
            continue
        base = github_slug(match.group(1))
        count = seen.get(base, 0)
        seen[base] = count + 1
        anchors.add(base if count == 0 else f"{base}-{count}")
    return anchors


def validate_markdown_links(path: Path) -> None:
    text = read_text(path)
    for raw_target in re.findall(r"(?<!!)\[[^\]]*\]\(([^)]+)\)", text):
        target = raw_target.strip().split(maxsplit=1)[0].strip("<>")
        if not target or re.match(r"^(?:https?://|mailto:)", target):
            continue
        decoded = unquote(target)
        file_part, separator, anchor = decoded.partition("#")
        linked = path if not file_part else (path.parent / file_part).resolve()
        try:
            linked.relative_to(ROOT.resolve())
        except ValueError:
            fail(f"Local link escapes repository: {path.relative_to(ROOT)} -> {target}")
        if not linked.is_file():
            fail(f"Broken local link: {path.relative_to(ROOT)} -> {target}")
        if separator and anchor and anchor not in anchors_for(linked):
            fail(f"Broken Markdown anchor: {path.relative_to(ROOT)} -> {target}")


def validate_inventory() -> None:
    actual = {
        str(path.relative_to(SKILL))
        for path in SKILL.rglob("*")
        if path.is_file()
    }
    if actual != EXPECTED_SKILL_FILES:
        fail(
            "Skill inventory mismatch: "
            f"missing={sorted(EXPECTED_SKILL_FILES - actual)} "
            f"unexpected={sorted(actual - EXPECTED_SKILL_FILES)}"
        )
    if (SKILL / "manifest.txt").exists() or (ROOT / "manifest.txt").exists():
        fail("Drift-prone manifest.txt must not be present")


def validate_frontmatter_and_yaml() -> None:
    metadata, body = parse_frontmatter(SKILL / "SKILL.md")
    if set(metadata) != {"name", "description", "license", "metadata"}:
        fail(f"Unexpected SKILL.md frontmatter keys: {sorted(metadata)}")
    if metadata["name"] != "feynman-rigorous-learning":
        fail("Skill name mismatch")
    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", str(metadata["name"])):
        fail("Skill name violates Agent Skills naming rules")
    if metadata["name"] != SKILL.name:
        fail("Skill name must match its parent directory")
    description = metadata["description"]
    if not isinstance(description, str) or not 1 <= len(description) <= 1024:
        fail("Skill description must contain 1-1024 characters")
    if metadata["license"] != "MIT":
        fail("Skill license must be MIT")
    extra = metadata["metadata"]
    if extra != {"author": "0neblaze", "version": "1.0.0"}:
        fail(f"Unexpected author/version metadata: {extra}")
    if not body.strip():
        fail("SKILL.md body is empty")

    openai_yaml = yaml.safe_load(read_text(SKILL / "agents" / "openai.yaml"))
    if set(openai_yaml) != {"interface"}:
        fail("agents/openai.yaml must contain optional interface metadata only")
    interface = openai_yaml["interface"]
    expected_interface_keys = {"display_name", "short_description", "default_prompt"}
    if set(interface) != expected_interface_keys:
        fail("Unexpected agents/openai.yaml interface keys")
    if not all(isinstance(value, str) for value in interface.values()):
        fail("All agents/openai.yaml interface values must be strings")
    if not 25 <= len(interface["short_description"]) <= 64:
        fail("openai.yaml short_description must contain 25-64 characters")
    if "$feynman-rigorous-learning" not in interface["default_prompt"]:
        fail("openai.yaml default_prompt must mention $feynman-rigorous-learning")

    workflow_path = ROOT / ".github" / "workflows" / "validate.yml"
    workflow = yaml.safe_load(read_text(workflow_path))
    if not isinstance(workflow, dict) or not isinstance(workflow.get("jobs"), dict):
        fail("GitHub Actions workflow is not a valid YAML job mapping")
    workflow_text = read_text(workflow_path)
    action_refs = re.findall(r"uses:\s*[^@\s]+@([^\s#]+)", workflow_text)
    if not action_refs or any(not re.fullmatch(r"[0-9a-f]{40}", ref) for ref in action_refs):
        fail("Every GitHub Action must be pinned to a full commit SHA")


def validate_content_policy() -> None:
    han = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff]")
    provider = re.compile(
        r"\b(?:Codex|Claude(?: Code)?|OpenAI|Anthropic|ChatGPT|Gemini|MCP)\b",
        re.IGNORECASE,
    )
    local_path = re.compile(r"(?:/Users/|/home/[^/]+/|[A-Za-z]:\\Users\\)")
    secret = re.compile(
        r"(?:AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9_-]{20,}|BEGIN [A-Z ]+PRIVATE KEY)"
    )

    for path in CORE_MARKDOWN:
        text = read_text(path)
        if han.search(text):
            fail(f"Chinese residue in canonical English content: {path.relative_to(ROOT)}")
        if provider.search(text):
            fail(f"Provider binding in canonical core: {path.relative_to(ROOT)}")
        if local_path.search(text):
            fail(f"Machine-specific absolute path: {path.relative_to(ROOT)}")

    for path in ROOT.rglob("*"):
        if any(part in {".git", "__pycache__"} for part in path.parts):
            continue
        if path.is_symlink():
            fail(f"Repository symlink is not allowed: {path.relative_to(ROOT)}")
        if not path.is_file():
            continue
        text = read_text(path)
        if secret.search(text):
            fail(f"Possible secret in {path.relative_to(ROOT)}")
        if path.suffix in {".pyc", ".pyo"} or "__pycache__" in path.parts:
            fail(f"Generated Python cache found: {path.relative_to(ROOT)}")

    shell_mode = (ROOT / "install.sh").stat().st_mode
    if not shell_mode & stat.S_IXUSR:
        fail("install.sh must be executable")


def validate_skip_governance() -> None:
    governed = [SKILL / "SKILL.md", *sorted((SKILL / "prompts").glob("*.md")), *sorted((SKILL / "references").glob("*.md"))]
    for path in governed:
        text = read_text(path)
        missing = sorted(field for field in SKIP_FIELDS if field not in text)
        if missing:
            fail(f"Incomplete SkipRecord schema in {path.relative_to(ROOT)}: {missing}")
        for phrase in ("faster", "permission", "readability", "Mastery", "Validation"):
            if phrase.lower() not in text.lower():
                fail(f"Missing skip-governance concept {phrase!r} in {path.relative_to(ROOT)}")


def validate_product_invariants() -> None:
    skill_text = read_text(SKILL / "SKILL.md")
    for relative in (
        "prompts/01-intuition-builder.md",
        "prompts/02-feynman-interrogator.md",
        "prompts/03-formal-reconstruction.md",
        "prompts/04-mastery-transfer-examiner.md",
        "references/lesson-deep-dive-mode.md",
        "references/exercise-deep-analysis-mode.md",
        "references/mind-map-and-synthesis.md",
    ):
        if f"]({relative})" not in skill_text:
            fail(f"SKILL.md does not route to {relative}")

    lesson = read_text(SKILL / "references" / "lesson-deep-dive-mode.md")
    for phrase in ("complete readable source", "Coverage Ledger", "contiguous logical blocks", "every page"):
        if phrase.lower() not in lesson.lower():
            fail(f"Lesson mode missing invariant: {phrase}")

    exercise = read_text(SKILL / "references" / "exercise-deep-analysis-mode.md")
    for phrase in (
        "do not solve any question",
        "exactly four top-level",
        "Complete Chinese translation",
        "Complete English translation",
        "step_by_step_solution",
        "justification_basis",
        "verification",
        "examiner_intent",
        "common_errors",
        "continue",
    ):
        if phrase.lower() not in exercise.lower():
            fail(f"Exercise mode missing invariant: {phrase}")

    synthesis = read_text(SKILL / "references" / "mind-map-and-synthesis.md")
    for key in ("source_coverage", "established_understanding", "demonstrated_mastery", "pending_review", "mindmap"):
        if key not in synthesis:
            fail(f"Synthesis reference missing key: {key}")

    for reference in sorted((SKILL / "references").glob("*.md")):
        lines = read_text(reference).splitlines()
        if len(lines) > 100 and not any("Table of contents" in line for line in lines[:30]):
            fail(f"Long reference lacks a short table of contents: {reference.relative_to(ROOT)}")


def validate_readme_correspondence() -> None:
    english = [
        line[3:].strip()
        for line in read_text(ROOT / "README.md").splitlines()
        if line.startswith("## ")
    ]
    chinese = [
        line[3:].strip()
        for line in read_text(ROOT / "README.zh-CN.md").splitlines()
        if line.startswith("## ")
    ]
    if len(english) != len(chinese):
        fail(f"README section count mismatch: English={english}, Chinese={chinese}")
    expected_english = [
        "Install in one command",
        "Contents",
        "Why this skill",
        "Learning modes",
        "Workflow",
        "Mandatory-step governance",
        "Evidence model",
        "Language behavior",
        "Example requests",
        "Installation options",
        "Security and permission boundaries",
        "Project structure",
        "Validation",
        "License",
    ]
    expected_chinese = [
        "一条命令安装",
        "目录",
        "为什么需要这个 Skill",
        "学习模式",
        "工作流",
        "强制步骤治理",
        "证据模型",
        "语言行为",
        "请求示例",
        "安装选项",
        "安全与权限边界",
        "项目结构",
        "验证",
        "许可证",
    ]
    if english != expected_english or chinese != expected_chinese:
        fail("README section order or correspondence changed")


def main() -> int:
    validate_inventory()
    validate_frontmatter_and_yaml()
    validate_content_policy()
    validate_skip_governance()
    validate_product_invariants()
    validate_readme_correspondence()
    for path in [ROOT / "README.md", ROOT / "README.zh-CN.md", *CORE_MARKDOWN]:
        validate_markdown_links(path)
    license_text = read_text(ROOT / "LICENSE")
    if "Copyright (c) 2026 Yiyang Guo" not in license_text:
        fail("Root MIT copyright is incorrect")
    if read_text(SKILL / "LICENSE") != license_text:
        fail("Root and bundled MIT licenses differ")
    print("Repository static validation: PASS")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except AssertionError as exc:
        print(f"Repository static validation: FAIL: {exc}", file=sys.stderr)
        raise SystemExit(1)
