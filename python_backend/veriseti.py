import ultralytics
from ultralytics import YOLO
from IPython.display import display, Image
import os

from roboflow import Roboflow
rf = Roboflow(api_key="KENDİ ANAHTARINIZI GİRİNİZ")
project = rf.workspace("model-1-rv7xd").project("subway-oktfn")
version = project.version(7)
dataset = version.download("yolov11")

!yolo task=detect mode=train model=yolo11s.pt data={dataset.location}/data.yaml epochs=50 imgsz=640 plots=True