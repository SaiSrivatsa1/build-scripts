"""Smoke tests for the opencv-python-headless wheel built on s390x."""
import os
import re

import cv2
import numpy as np
import pytest


def test_version():
    assert cv2.__version__.startswith("4.13.0")


def test_imported_from_site_packages():
    assert "site-packages" in cv2.__file__, cv2.__file__


def test_build_information_headless_with_ffmpeg():
    info = cv2.getBuildInformation()
    assert re.search(r"GUI:\s+NONE", info), "GUI backend present in headless build"
    video_io = info[info.find("Video I/O:"):][:600]
    assert re.search(r"FFMPEG:\s+YES", info), "FFmpeg video I/O missing:\n" + video_io


def test_png_roundtrip_8bit():
    img = np.arange(64 * 48 * 3, dtype=np.uint32).astype(np.uint8).reshape(48, 64, 3)
    ok, buf = cv2.imencode(".png", img)
    assert ok
    out = cv2.imdecode(buf, cv2.IMREAD_UNCHANGED)
    assert np.array_equal(img, out)


def test_png_roundtrip_16bit_endianness():
    img = (np.arange(32 * 32, dtype=np.uint32) * 257 % 65536).astype(np.uint16).reshape(32, 32)
    ok, buf = cv2.imencode(".png", img)
    assert ok
    out = cv2.imdecode(buf, cv2.IMREAD_UNCHANGED)
    assert out.dtype == np.uint16
    assert np.array_equal(img, out)


def test_tiff_roundtrip_float32_endianness():
    img = (np.arange(16 * 16, dtype=np.float32) / 7.0).reshape(16, 16)
    ok, buf = cv2.imencode(".tiff", img)
    assert ok
    out = cv2.imdecode(buf, cv2.IMREAD_UNCHANGED)
    assert out.dtype == np.float32
    assert np.array_equal(img, out)


def test_jpeg_roundtrip_is_close():
    img = np.full((64, 64, 3), 128, dtype=np.uint8)
    ok, buf = cv2.imencode(".jpg", img)
    assert ok
    out = cv2.imdecode(buf, cv2.IMREAD_COLOR)
    assert out.shape == img.shape
    assert np.abs(out.astype(int) - img.astype(int)).max() <= 3


def test_cvtcolor_known_values():
    bgr = np.array([[[255, 0, 0], [0, 255, 0], [0, 0, 255]]], dtype=np.uint8)
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    assert gray.tolist() == [[29, 150, 76]]


def test_resize_shape():
    img = np.zeros((100, 200, 3), dtype=np.uint8)
    assert cv2.resize(img, (50, 25)).shape == (25, 50, 3)


def test_gaussian_blur_preserves_constant_image():
    img = np.full((32, 32), 77, dtype=np.uint8)
    out = cv2.GaussianBlur(img, (5, 5), 0)
    assert np.array_equal(img, out)


def test_bundled_haar_cascade_loads():
    path = os.path.join(cv2.data.haarcascades, "haarcascade_frontalface_default.xml")
    assert os.path.isfile(path)
    assert not cv2.CascadeClassifier(path).empty()


def test_video_first_frame_shape():
    path = os.environ.get("OPENCV_SAMPLE_VIDEO", "")
    if not os.path.isfile(path):
        pytest.skip("sample video not available")
    cap = cv2.VideoCapture(path)
    assert cap.isOpened()
    ok, frame = cap.read()
    cap.release()
    assert ok
    assert frame.shape == (720, 1280, 3)
