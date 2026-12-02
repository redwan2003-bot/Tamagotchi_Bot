import urllib.request
import zipfile
import os

url = 'https://files.openscad.org/OpenSCAD-2021.01-x86-64.zip'
zip_dest = r'e:\Customer Projects\cad\openscad.zip'
extract_dest = r'e:\Customer Projects\cad\openscad_bin'

print(f"Downloading OpenSCAD portable from {url}...")
req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
with urllib.request.urlopen(req, timeout=30) as resp, open(zip_dest, 'wb') as out_f:
    out_f.write(resp.read())

print(f"Downloaded: {os.path.getsize(zip_dest)} bytes. Extracting to {extract_dest}...")
with zipfile.ZipFile(zip_dest, 'r') as z:
    z.extractall(extract_dest)

print("Extraction complete!")
if os.path.exists(zip_dest):
    os.remove(zip_dest)
