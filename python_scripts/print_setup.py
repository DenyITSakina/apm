import pyautogui
import time
import sys
import os

if sys.platform == 'win32':
    os.system('chcp 65001 > nul')

# Langsung eksekusi tanpa delay
pyautogui.click(231, 261)
time.sleep(0.1)
pyautogui.click(206, 292)
time.sleep(0.1)
pyautogui.click(399, 297)
time.sleep(0.1)
pyautogui.click(358, 343)
print("DONE!")