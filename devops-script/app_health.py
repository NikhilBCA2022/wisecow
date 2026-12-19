import urllib.request
import urllib.error

# Application URL
url = "https://www.google.com"

print("Checking Application Health...")

try:

    # Send HTTP request
    response = urllib.request.urlopen(url, timeout=5)

    # Get HTTP status code
    status = response.status

    print("HTTP Status Code:", status)

    if 200 <= status < 300:
        print("Application Status: UP")
    else:
        print("Application Status: DOWN")

except Exception as e:

    print("Application Status: DOWN")
    print("Error:", e)

