from pathlib import Path

import requests


root = Path(r"F:\AI_Workspace")
ref_audio_path = root / "voices" / "nice_voice.wav"
output_audio_path = root / "outputs" / "final_dubbing.wav"
output_audio_path.parent.mkdir(parents=True, exist_ok=True)

api_url = "http://127.0.0.1:9880/tts"

payload = {
    "text": "This is a test of the local RTX 5060 dubbing system, running entirely on the F drive.",
    "text_lang": "en",
    "ref_audio_path": str(ref_audio_path),
    "prompt_lang": "zh",
    "prompt_text": "这是参考音频里的提示文本。",
    "text_split_method": "cut5",
    "batch_size": 1,
}

print("Calling GPT-SoVITS API...")
response = requests.post(api_url, json=payload, stream=True, timeout=300)

if response.status_code == 200:
    with output_audio_path.open("wb") as f:
        for chunk in response.iter_content(chunk_size=8192):
            if chunk:
                f.write(chunk)
    print(f"Saved: {output_audio_path}")
else:
    print("Request failed")
    print(response.status_code)
    print(response.text)
