import subprocess
import os

xora_web_dir = "/Users/rayen/Desktop/Xora/Xora-web"
mobile_web_dir = "/Users/rayen/Desktop/Xora/Xora-mobile/assets/web"

# Create a temporary entry point in Xora-web to bundle the packages already installed there
entry_file = os.path.join(xora_web_dir, "temp_entry.js")
with open(entry_file, "w") as f:
    f.write("""
import { HashConnect } from 'hashconnect';
import { LedgerId } from '@hashgraph/sdk';
window.HashConnect = HashConnect;
window.LedgerId = LedgerId;
""")

esbuild_path = os.path.join(xora_web_dir, "node_modules", ".bin", "esbuild")
out_file = os.path.join(mobile_web_dir, "bundle.js")

result = subprocess.run(
    [esbuild_path, entry_file, "--bundle", "--minify", f"--outfile={out_file}"],
    cwd=xora_web_dir,
    capture_output=True,
    text=True
)

print("STDOUT:", result.stdout)
print("STDERR:", result.stderr)

os.remove(entry_file)
