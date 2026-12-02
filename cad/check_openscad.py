import urllib.request
import re

url = 'https://files.openscad.org/'
req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
with urllib.request.urlopen(req, timeout=5) as resp:
    html = resp.read().decode('utf-8', errors='ignore')
    zips = [z for z in re.findall(r'href=[\"\'](OpenSCAD-2021[^\"\']+\.zip)[\"\']', html, re.I)]
    print("2021 zips:", zips)
