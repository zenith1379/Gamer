from http.server import BaseHTTPRequestHandler, HTTPServer
import cgi
import json
import os
from pathlib import Path
import tempfile


HOST = "127.0.0.1"
PORT = 8765
PIPELINES = {}


def pdf_to_page_images(path):
    try:
        import fitz
        from PIL import Image
    except Exception as exc:
        raise RuntimeError("PDF OCR cần: pip install pymupdf pillow") from exc

    pages = []
    doc = fitz.open(path)
    for index, page in enumerate(doc, start=1):
        pix = page.get_pixmap(matrix=fitz.Matrix(2, 2), alpha=False)
        img_path = os.path.join(tempfile.gettempdir(), f"paddle_ocr_page_{os.getpid()}_{index}.png")
        Image.frombytes("RGB", [pix.width, pix.height], pix.samples).save(img_path)
        pages.append((index, img_path))
    return pages


def markdown_from_result(res):
    md = getattr(res, "markdown", None)
    if isinstance(md, dict):
        return md.get("markdown_text") or md.get("text") or md.get("markdown") or ""
    if isinstance(md, str):
        return md
    if isinstance(res, dict):
        return res.get("markdown_text") or res.get("text") or json.dumps(res, ensure_ascii=False)
    return str(res)


def run_basic_ocr(path):
    try:
        from paddleocr import PaddleOCR
    except Exception as exc:
        raise RuntimeError("Chưa cài PaddleOCR. Chạy: pip install paddleocr pymupdf pillow") from exc

    if "basic" not in PIPELINES:
        PIPELINES["basic"] = PaddleOCR(use_angle_cls=True, lang="en")
    ocr = PIPELINES["basic"]

    pages = pdf_to_page_images(path) if path.lower().endswith(".pdf") else [(1, path)]
    text_parts = []
    for page_no, img_path in pages:
        result = ocr.ocr(img_path, cls=True)
        lines = []
        for block in result or []:
            for item in block or []:
                if len(item) >= 2 and item[1]:
                    lines.append(str(item[1][0]))
        if lines:
            text_parts.append(f"Page {page_no}\n" + "\n".join(lines))
    return "\n\n".join(text_parts), len(pages)


def run_pp_doclayout_v3(path):
    try:
        from paddleocr import PPStructureV3
    except Exception as exc:
        raise RuntimeError(
            "PP-DocLayoutV3/PP-StructureV3 cần PaddleOCR 3.x. Chạy: pip install -U \"paddleocr[doc-parser]\" pymupdf pillow"
        ) from exc

    if "pp_structure_v3" not in PIPELINES:
        try:
            PIPELINES["pp_structure_v3"] = PPStructureV3(layout_detection_model_name="PP-DocLayoutV3")
        except TypeError:
            PIPELINES["pp_structure_v3"] = PPStructureV3()
    pipeline = PIPELINES["pp_structure_v3"]
    output = pipeline.predict(input=path)
    markdown_list = []
    pages = 0
    for res in output:
        pages += 1
        md = getattr(res, "markdown", None)
        markdown_list.append(md if isinstance(md, dict) else {"markdown_text": markdown_from_result(res)})
    if hasattr(pipeline, "concatenate_markdown_pages"):
        text = pipeline.concatenate_markdown_pages(markdown_list)
    else:
        text = "\n\n".join(markdown_from_result(item) for item in markdown_list)
    return text, pages


def run_paddle_ocr_vl(path):
    try:
        from paddleocr import PaddleOCRVL
    except Exception as exc:
        raise RuntimeError(
            "PaddleOCR-VL cần PaddleOCR 3.x doc-parser/VL. Chạy: pip install -U \"paddleocr[doc-parser]\" pymupdf pillow"
        ) from exc

    if "paddle_ocr_vl_16" not in PIPELINES:
        try:
            PIPELINES["paddle_ocr_vl_16"] = PaddleOCRVL(pipeline_version="v1.6")
        except TypeError:
            PIPELINES["paddle_ocr_vl_16"] = PaddleOCRVL()
    pipeline = PIPELINES["paddle_ocr_vl_16"]
    pages_res = list(pipeline.predict(input=path))
    pages = len(pages_res)
    if hasattr(pipeline, "restructure_pages"):
        try:
            output = pipeline.restructure_pages(
                pages_res,
                merge_tables=True,
                relevel_titles=True,
                concatenate_pages=True,
            )
            return markdown_from_result(output), pages
        except TypeError:
            output = pipeline.restructure_pages(pages_res)
            return markdown_from_result(output), pages
    return "\n\n".join(markdown_from_result(res) for res in pages_res), pages


def run_ocr(path, engine):
    if engine == "pp_doclayout_v3":
        return run_pp_doclayout_v3(path)
    if engine == "paddle_ocr_vl_16":
        return run_paddle_ocr_vl(path)
    return run_basic_ocr(path)


class Handler(BaseHTTPRequestHandler):
    def do_OPTIONS(self):
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()

    def do_GET(self):
        if self.path != "/health":
            self.send_error(404, "Not found")
            return
        body = json.dumps({"ok": True, "engines": ["paddle_basic", "pp_doclayout_v3", "paddle_ocr_vl_16"]}).encode("utf-8")
        self.send_response(200)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if self.path != "/ocr":
            self.send_error(404, "Not found")
            return
        try:
            form = cgi.FieldStorage(
                fp=self.rfile,
                headers=self.headers,
                environ={
                    "REQUEST_METHOD": "POST",
                    "CONTENT_TYPE": self.headers.get("Content-Type", ""),
                },
            )
            field = form["file"]
            engine = form.getfirst("engine", "paddle_basic")
            suffix = os.path.splitext(field.filename or "upload.pdf")[1] or ".pdf"
            with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as tmp:
                tmp.write(field.file.read())
                tmp_path = tmp.name
            text, pages = run_ocr(tmp_path, engine)
            body = json.dumps({"text": text, "pages": pages, "engine": engine}, ensure_ascii=False).encode("utf-8")
            self.send_response(200)
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        except Exception as exc:
            body = str(exc).encode("utf-8", "replace")
            self.send_response(500)
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)


if __name__ == "__main__":
    print(f"PaddleOCR server: http://{HOST}:{PORT}/ocr")
    print("Engines: paddle_basic, pp_doclayout_v3, paddle_ocr_vl_16")
    HTTPServer((HOST, PORT), Handler).serve_forever()
