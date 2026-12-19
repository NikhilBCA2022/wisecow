import os
import shutil
from datetime import datetime

# Source directory
source = "/home/nikhil/Documents"

# Backup destination
destination = "/home/nikhil/Backups"

try:

    # Create backup directory if it does not exist
    os.makedirs(destination, exist_ok=True)

    # Get current date and time
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")

    # Backup filename
    backup_name = "backup_" + timestamp

    # Create ZIP backup
    shutil.make_archive(
        os.path.join(destination, backup_name),
        'zip',
        source
    )

    print("Backup Successful!")
    print("Backup Location:", destination)
    print("Backup File:", backup_name + ".zip")

except Exception as e:

    print("Backup Failed!")
    print("Error:", e)

