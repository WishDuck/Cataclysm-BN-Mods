import json
import sys

def merge_json_files(paths):
    merged = {}

    for path in paths:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)

        if not isinstance(data, dict):
            raise ValueError(f"{path} must contain a JSON object")

        for key, value in data.items():
            if key not in merged:
                merged[key] = value
            elif isinstance(merged[key], list) and isinstance(value, list):
                merged[key].extend(value)
            else:
                merged[key] = [merged[key], value]

    return merged

if __name__ == "__main__":
    if len(sys.argv) < 3:
        raise SystemExit("Usage: python merge.py INPUT [INPUT ...] OUTPUT")

    *input_files, output_file = sys.argv[1:]

    result = merge_json_files(input_files)

    with open(output_file, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=2, ensure_ascii=False)

