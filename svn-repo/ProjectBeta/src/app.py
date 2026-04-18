#!/usr/bin/env python3
import configparser
import os


def load_config(path: str) -> configparser.ConfigParser:
    cfg = configparser.ConfigParser()
    cfg.read(path)
    return cfg


def greet(name: str) -> str:
    return f"Welcome to ProjectBeta, {name}!"


if __name__ == "__main__":
    cfg_path = os.path.join(os.path.dirname(__file__), '..', 'config', 'settings.ini')
    cfg = load_config(cfg_path)
    app_name = cfg.get('app', 'name', fallback='ProjectBeta')
    print(greet(app_name))
