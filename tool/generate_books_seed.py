#!/usr/bin/env python3
"""번들 카탈로그(assets/data/books.reviewed.json)에서 서버 books 시드 SQL을 만든다.

사용: python3 tool/generate_books_seed.py > supabase/seeds/books_reviewed.sql
reviewed 도서만 포함한다. 출력은 입력이 같으면 항상 같다(정렬·고정 형식).
"""
import json
import sys
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "assets/data/books.reviewed.json"


def q(text):
    return "'" + text.replace("'", "''") + "'"


def arr(items):
    if not items:
        return "'{}'::text[]"
    return "array[" + ", ".join(q(i) for i in items) + "]::text[]"


def nullable(value):
    return "null" if value is None else q(value)


def row(book):
    reasons = json.dumps(book["recommendationReasons"], ensure_ascii=False, sort_keys=True)
    return (
        "  ("
        + ", ".join(
            [
                q(book["id"]),
                q(book["title"]),
                q(book["author"]),
                nullable(book["publisher"]),
                nullable(book["publishedOn"]),
                nullable(book["isbn"]),
                arr(book["genres"]),
                arr(book["themes"]),
                arr(book["keywords"]),
                arr(book["restGoals"]),
                q(book["readingBurden"]),
                q(book["summary"]),
                q(reasons) + "::jsonb",
                nullable(book["coverAsset"]),
                q(book["reviewStatus"]),
                "true" if book["isActive"] else "false",
                q(book["catalogVersion"]),
            ]
        )
        + ")"
    )


def main():
    data = json.loads(SRC.read_text(encoding="utf-8"))
    books = sorted(
        (b for b in data["books"] if b["reviewStatus"] == "reviewed"),
        key=lambda b: b["id"],
    )
    cols = (
        "id, title, author, publisher, published_on, isbn, genres, themes, keywords, "
        "rest_goals, reading_burden, summary, recommendation_reasons, cover_asset, "
        "review_status, is_active, catalog_version"
    )
    # 재실행이 운영 상태를 되돌리지 않게 상태 열은 갱신하지 않는다. 새 행에만
    # 초기값(reviewed/활성)이 들어가고, 이후 비활성화·검수 상태 변경은 유지된다.
    keep = {"id", "review_status", "is_active"}
    update = ",\n".join(
        f"  {c} = excluded.{c}"
        for c in [c.strip() for c in cols.split(",") if c.strip() not in keep]
    )
    out = [
        "-- 생성 파일: tool/generate_books_seed.py (assets/data/books.reviewed.json, reviewed만).",
        "-- 직접 고치지 말고 JSON을 고친 뒤 다시 생성한다. 마이그레이션이 아니라 의도적으로",
        "-- 적용하는 데이터 적재 스크립트이다(서비스 역할/로컬 db 접속).",
        "-- 다시 실행해도 안전하다. 기존 행은 내용 열만 갱신하고 review_status·is_active·",
        "-- withdrawn_at/withdrawn_reason은 건드리지 않으므로, 비활성화되거나 권리·안전",
        "-- 철회된 도서는 시드를 다시 적용해도 되살아나지 않는다.",
        f"-- catalogVersion: {data['catalogVersion']}, 도서 {len(books)}권",
        "begin;",
        f"insert into public.books ({cols}) values",
        ",\n".join(row(b) for b in books),
        "on conflict (id) do update set",
        update + ";",
        "commit;",
        "",
    ]
    sys.stdout.write("\n".join(out))


if __name__ == "__main__":
    main()
