# STEP 1: download the Olist data from Kaggle and unpack the CSV files into data/raw.

import zipfile

import requests

URL = "https://www.kaggle.com/api/v1/datasets/download/olistbr/brazilian-ecommerce"

# Download the zip file (about 45 MB)
response = requests.get(URL, timeout=300)
response.raise_for_status()  # stop if the download did not work

with open("data/olist.zip", "wb") as file:
    file.write(response.content)

# Unpack it
with zipfile.ZipFile("data/olist.zip") as zip_file:
    zip_file.extractall("data/raw")
    print("Files in data/raw:", zip_file.namelist())
