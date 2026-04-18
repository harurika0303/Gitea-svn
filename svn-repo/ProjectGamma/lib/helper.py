#!/usr/bin/env python3
from datetime import datetime


def now_str() -> str:
    """現在日時を文字列で返す"""
    return datetime.now().strftime("%Y-%m-%d %H:%M:%S")


def slugify(text: str) -> str:
    """テキストをスラッグ形式に変換する"""
    return text.lower().replace(" ", "-")


def chunk(lst: list, size: int) -> list:
    """リストを指定サイズのチャンクに分割する"""
    return [lst[i:i + size] for i in range(0, len(lst), size)]
