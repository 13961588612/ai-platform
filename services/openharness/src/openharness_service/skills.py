from pathlib import Path

from openharness_service.config import settings


def list_skills() -> list[dict[str, str]]:
    skills_path = Path(settings.skills_dir)
    if not skills_path.exists():
        return []

    skills: list[dict[str, str]] = []
    for skill_dir in sorted(skills_path.iterdir()):
        if not skill_dir.is_dir():
            continue
        skill_file = skill_dir / "SKILL.md"
        if not skill_file.exists():
            continue
        skills.append(
            {
                "id": skill_dir.name,
                "name": skill_dir.name,
                "path": str(skill_file),
            }
        )
    return skills


def load_skill(skill_id: str) -> str | None:
    skill_file = Path(settings.skills_dir) / skill_id / "SKILL.md"
    if not skill_file.exists():
        return None
    return skill_file.read_text(encoding="utf-8")
