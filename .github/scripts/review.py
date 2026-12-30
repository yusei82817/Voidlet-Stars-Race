import os
import subprocess
from datetime import datetime
from google import genai

def get_cmd(cmd):
    return subprocess.check_output(cmd, shell=True, text=True).strip()

diff = get_cmd("git diff HEAD~1 HEAD")
if not diff:
    raise SystemExit(0)

changed_files = get_cmd("git diff --name-only HEAD~1 HEAD").splitlines()
all_files = get_cmd("git ls-files")

# 変更されたファイルの全文を取得（大きすぎるファイルは省略などの調整も可）
context_parts = []
for f in changed_files:
    if os.path.isfile(f):
        with open(f, "r", encoding="utf-8", errors="ignore") as fp:
            context_parts.append(f"--- FILE: {f} ---\n{fp.read()[:15000]}")

prompt = f"""
あなたはコードレビュアーです。
以下のコミット差分と変更ファイルの内容を見て、他ファイルとのつながり（import、関数名・引数、型、設計、ファイル構成など）に不自然な点やバグの可能性がある箇所があれば指摘してください。

問題がなければ厳密に「NO_ISSUE」とだけ返してください。

## リポジトリのファイル一覧
{all_files}

## コミット差分
{diff[:15000]}

## 変更ファイルの内容
{chr(10).join(context_parts)}
"""

client = genai.Client()
response = client.models.generate_content(
    model="gemini-2.5-flash",
    contents=prompt,
)
result = (response.text or "").strip()

if result and result != "NO_ISSUE":
    os.makedirs("reviews", exist_ok=True)
    short_sha = get_cmd("git rev-parse --short HEAD")
    date_str = datetime.now().strftime("%Y%m%d_%H%M%S")
    out_path = f"reviews/{date_str}_{short_sha}.md"
    with open(out_path, "w", encoding="utf-8") as fp:
        fp.write(f"# Code Review ({short_sha})\n\n{result}\n")
