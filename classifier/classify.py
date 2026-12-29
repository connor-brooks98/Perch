"""Local bird classifier (Phase 3).

Wraps the AIY/Coral iNaturalist-birds MobileNet-v2 TFLite model. Preprocessing
letterboxes the input (resize preserving aspect ratio, pad to the model's
square input size with bicubic interpolation) before feeding quantized uint8,
then dequantizes the output to real probabilities. Letterboxing avoids
squashing/stretching non-square crops, which otherwise slightly distorts the
bird's proportions before classification.

Model files are NOT bundled. Install the verified pair under classifier/model/
(see the README there):
    model/current/model.tflite    — the quantized iNat bird classifier
    model/current/labels.txt      — matching labels, one per line
"""
from __future__ import annotations

import sys
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image

try:  # the lightweight runtime we install on the Pi
    from tflite_runtime.interpreter import Interpreter
except ImportError:  # fallback so the module imports anywhere for testing
    from tensorflow.lite import Interpreter  # type: ignore

sys.path.insert(0, "/app")
from common.labels import is_bird, read_labels, split_label  # noqa: E402


@dataclass
class Prediction:
    index: int
    label: str          # raw label text
    common_name: str
    scientific: str | None
    confidence: float

    @property
    def is_bird(self) -> bool:
        return is_bird(self.label)


class BirdClassifier:
    def __init__(self, model_path: str | Path, labels_path: str | Path):
        model_path, labels_path = Path(model_path), Path(labels_path)
        if not model_path.exists() or not labels_path.exists():
            raise FileNotFoundError(
                "Missing model files. Expected:\n"
                f"  {model_path}\n  {labels_path}\n"
                "See classifier/model/README.md for where to get them."
            )
        self.interp = Interpreter(model_path=str(model_path))
        self.interp.allocate_tensors()
        self.inp = self.interp.get_input_details()[0]
        self.out = self.interp.get_output_details()[0]
        _, self.height, self.width, _ = self.inp["shape"]
        self.labels = read_labels(labels_path.read_text(encoding="utf-8"))

    def _letterbox(self, image: Image.Image, padding_color: int = 0) -> Image.Image:
        """Resize preserving aspect ratio, then pad to the model's exact
        input size instead of stretching. A bird crop is rarely square, so a
        plain resize distorts its proportions; letterboxing keeps the bird's
        real shape and pads the margins instead."""
        src_w, src_h = image.size
        scale = min(self.width / src_w, self.height / src_h)
        new_w = max(1, round(src_w * scale))
        new_h = max(1, round(src_h * scale))
        resized = image.resize((new_w, new_h), Image.Resampling.BICUBIC)

        canvas = Image.new("RGB", (self.width, self.height), (padding_color,) * 3)
        paste_x = (self.width - new_w) // 2
        paste_y = (self.height - new_h) // 2
        canvas.paste(resized, (paste_x, paste_y))
        return canvas

    def _preprocess(self, image: Image.Image) -> np.ndarray:
        img = self._letterbox(image.convert("RGB"))
        arr = np.asarray(img)
        if self.inp["dtype"] == np.float32:
            arr = (np.float32(arr) - 127.5) / 127.5
        else:  # quantized uint8 model — feed bytes straight through
            arr = arr.astype(self.inp["dtype"])
        return np.expand_dims(arr, axis=0)

    def classify(self, image_path: str | Path) -> Prediction:
        with Image.open(image_path) as image:
            tensor = self._preprocess(image)
        self.interp.set_tensor(self.inp["index"], tensor)
        self.interp.invoke()
        raw = self.interp.get_tensor(self.out["index"])[0]

        scale, zero_point = self.out.get("quantization", (0.0, 0))
        scores = (scale * (raw.astype(np.float32) - zero_point)) if scale else raw.astype(np.float32)

        idx = int(np.argmax(scores))
        label = self.labels.get(idx, f"class_{idx}")
        common, scientific = split_label(label)
        return Prediction(idx, label, common, scientific, float(scores[idx]))
