"""Similarity alignment between two generated faces (ORB + RANSAC). Import or run: py -3.12 align.py a b"""
import sys
import numpy as np
import cv2


def similarity(src_path, dst_path, mask_top=0.0):
    a = cv2.imread(src_path, cv2.IMREAD_GRAYSCALE)
    b = cv2.imread(dst_path, cv2.IMREAD_GRAYSCALE)
    orb = cv2.ORB_create(6000, scaleFactor=1.2, nlevels=8, edgeThreshold=21)
    ka, da = orb.detectAndCompute(a, None)
    kb, db = orb.detectAndCompute(b, None)
    bf = cv2.BFMatcher(cv2.NORM_HAMMING)
    good = []
    for m in bf.knnMatch(da, db, k=2):
        if len(m) == 2 and m[0].distance < 0.78 * m[1].distance:
            good.append(m[0])
    pa = np.float32([ka[m.queryIdx].pt for m in good])
    pb = np.float32([kb[m.trainIdx].pt for m in good])
    M, inl = cv2.estimateAffinePartial2D(pa, pb, method=cv2.RANSAC, ransacReprojThreshold=6.0, maxIters=5000, confidence=0.999)
    n = int(inl.sum()) if inl is not None else 0
    return M, n, len(good)


def describe(M):
    s = float(np.hypot(M[0, 0], M[1, 0]))
    r = float(np.degrees(np.arctan2(M[1, 0], M[0, 0])))
    return f"scale {s:.3f} rot {r:.1f} tx {M[0,2]:.0f} ty {M[1,2]:.0f}"


if __name__ == "__main__":
    for i in range(1, len(sys.argv) - 1, 2):
        M, n, g = similarity(sys.argv[i], sys.argv[i + 1])
        print(sys.argv[i], "->", sys.argv[i + 1], n, "/", g, describe(M) if M is not None else "FAIL")
