import cv2
import numpy as np
import os
from PIL import Image

RAW_PATH = "D:/verilog_projects/edge_detect1/edge_detect1.sim/sim_1/behav/xsim/output.raw"
PNG_PATH = "D:/verilog_projects/edge_detect1/sobel_output.png"
WIDTH, HEIGHT = 640, 480

if not os.path.exists(RAW_PATH):
    print(f"ERROR: Cannot find raw file at {RAW_PATH}!")
else:
    print("Reading raw binary simulation data...")
    # Read the bytes directly into a numpy array
    raw_data = np.fromfile(RAW_PATH, dtype=np.uint8)
    print(f"Successfully read {len(raw_data)} bytes from file.")
    
    # Create a clean black canvas
    full_image = np.zeros((HEIGHT, WIDTH), dtype=np.uint8)
    
    try:
        # Reshape your 302,736 active pixels to fit the inner 476x636 frame
        core_array = raw_data.reshape((476, 636))
        
        # Paste the active edges right into the middle (skipping the 2-pixel borders)
        full_image[2:478, 2:638] = core_array
        
        # Save the finalized image
        cv2.imwrite(PNG_PATH, full_image)
        print(f"SUCCESS! Image saved directly to: {PNG_PATH}")
        
        # Automatically pop open the image viewer safely
        print("Opening system photo viewer...")
        viewer_img = Image.open(PNG_PATH)
        viewer_img.show()
        
    except ValueError as e:
        print(f"Alignment Error: Could not reshape data directly. {e}")
        print("Using fallback stream alignment...")
        expected = WIDTH * HEIGHT
        if len(raw_data) < expected:
            raw_data = np.pad(raw_data, (0, expected - len(raw_data)), 'constant')
        img_array = raw_data[:expected].reshape((HEIGHT, WIDTH))
        cv2.imwrite(PNG_PATH, img_array)
        Image.open(PNG_PATH).show()