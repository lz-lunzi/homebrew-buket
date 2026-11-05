#!/usr/bin/env python3
"""
Skill format converter: OpenClaw JSON schema <-> Nacos YAML frontmatter
Usage:
  python3 skill-format-converter.py to-nacos <input.json >output.md
  python3 skill-format-converter.py to-openclaw <input.md >output.json
"""
import json, sys, re

def to_nacos(openclaw_json):
    """OpenClaw JSON schema -> Nacos YAML frontmatter + markdown body"""
    skill = json.loads(openclaw_json)
    fm = "---\n"
    fm += f"version: {skill.get('version', '0.0.1')}\n"
    fm += f"name: {skill.get('name', '')}\n"
    fm += f"description: {json.dumps(skill.get('description', ''))}\n"
    if skill.get('allowed_tools'):
        fm += "allowed-tools:\n"
        for t in skill['allowed_tools']:
            fm += f"  - {t}\n"
    else:
        fm += "allowed-tools: []\n"
    fm += "---\n\n"
    fm += skill.get('body', skill.get('proposal_content', ''))
    return fm

def parse_yaml_frontmatter(text):
    """Simple YAML frontmatter parser"""
    m = re.match(r'^---\n(.*?)\n---\n?(.*)$', text, re.DOTALL)
    if not m:
        return {}, text
    fm_text, body = m.group(1), m.group(2)
    meta = {}
    for line in fm_text.split('\n'):
        if ':' in line:
            key, val = line.split(':', 1)
            key = key.strip()
            val = val.strip()
            if val.startswith('"') and val.endswith('"'):
                val = val[1:-1]
            elif val == '[]':
                val = []
            meta[key] = val
        elif line.strip().startswith('- '):
            if not isinstance(meta.get(key), list):
                meta[key] = []
            meta[key].append(line.strip()[2:])
    return meta, body

def to_openclaw(nacos_md):
    """Nacos YAML frontmatter -> OpenClaw JSON schema"""
    meta, body = parse_yaml_frontmatter(nacos_md)
    return json.dumps({
        "name": meta.get("name", ""),
        "description": meta.get("description", ""),
        "version": meta.get("version", "0.0.1"),
        "body": body.strip(),
        "allowed_tools": meta.get("allowed-tools", [])
    }, ensure_ascii=False, indent=2)

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "to-nacos"
    text = sys.stdin.read()
    if mode == "to-nacos":
        print(to_nacos(text))
    elif mode == "to-openclaw":
        print(to_openclaw(text))
    else:
        print(f"Unknown mode: {mode}. Use 'to-nacos' or 'to-openclaw'", file=sys.stderr)
        sys.exit(1)
