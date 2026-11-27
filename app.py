from flask import Flask, request
from markupsafe import escape

app = Flask(__name__)

@app.route("/")
def home():
    return """
    <!DOCTYPE html>
    <html>
      <head>
        <title>My AWS ECS Application</title>
      </head>
      <body>
        <h1>Welcome to My Python Web Application!</h1>
        <form action="/welcome" method="POST">
          <label for="username">Enter your name:</label>
          <input id="username" type="text" name="username" required>
          <button type="submit">Submit</button>
        </form>
      </body>
    </html>
    """

@app.route("/welcome", methods=["POST"])
def welcome():
    username = escape(request.form.get("username", "").strip())
    return f"""
    <!DOCTYPE html>
    <html>
      <body>
        <h1>Hello {username}!</h1>
        <p>Welcome to AWS ECS.</p>
        <a href="/">Go Back</a>
      </body>
    </html>
    """

@app.route("/health")
def health():
    return {"status": "healthy"}, 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
