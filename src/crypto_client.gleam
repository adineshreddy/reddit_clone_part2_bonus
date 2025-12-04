// Enhanced command-line REST API client for Reddit Clone with cryptography support
import argv
import gleam/http
import gleam/http/request
import gleam/httpc
import gleam/int
import gleam/io
import gleam/result
import gleam/string
import signature

pub type ClientCommand {
  GenerateKeys
  Register(username: String, public_key: String)
  GetPublicKey(user_id: String)
  CreateSubreddit(user_id: String, name: String, description: String)
  JoinSubreddit(user_id: String, subreddit_id: String)
  LeaveSubreddit(user_id: String, subreddit_id: String)
  CreatePost(
    user_id: String,
    subreddit_id: String,
    title: String,
    content: String,
    private_key: String,
  )
  CreateComment(user_id: String, post_id: String, content: String)
  VotePost(user_id: String, post_id: String, is_upvote: Bool)
  VoteComment(user_id: String, comment_id: String, is_upvote: Bool)
  GetFeed(user_id: String)
  SendMessage(from_user_id: String, to_user_id: String, content: String)
  GetMessages(user_id: String)
  GetStats
  Help
}

pub fn main() {
  let args = argv.load().arguments

  // Default API base URL
  let base_url = "http://localhost:8080"

  case parse_command(args) {
    Ok(command) -> {
      io.println("Executing command...")
      execute_command(base_url, command)
    }
    Error(err) -> {
      io.println("Error: " <> err)
      print_help()
    }
  }
}

fn parse_command(args: List(String)) -> Result(ClientCommand, String) {
  case args {
    ["genkeys"] | ["generate-keys"] -> Ok(GenerateKeys)

    ["register", username, public_key] -> Ok(Register(username, public_key))

    ["getkey", user_id] | ["get-public-key", user_id] ->
      Ok(GetPublicKey(user_id))

    ["create-subreddit", user_id, name, description] ->
      Ok(CreateSubreddit(user_id, name, description))

    ["join", user_id, subreddit_id] -> Ok(JoinSubreddit(user_id, subreddit_id))

    ["leave", user_id, subreddit_id] ->
      Ok(LeaveSubreddit(user_id, subreddit_id))

    ["post", user_id, subreddit_id, title, content, private_key] ->
      Ok(CreatePost(user_id, subreddit_id, title, content, private_key))

    ["comment", user_id, post_id, content] ->
      Ok(CreateComment(user_id, post_id, content))

    ["upvote-post", user_id, post_id] -> Ok(VotePost(user_id, post_id, True))

    ["downvote-post", user_id, post_id] -> Ok(VotePost(user_id, post_id, False))

    ["upvote-comment", user_id, comment_id] ->
      Ok(VoteComment(user_id, comment_id, True))

    ["downvote-comment", user_id, comment_id] ->
      Ok(VoteComment(user_id, comment_id, False))

    ["feed", user_id] -> Ok(GetFeed(user_id))

    ["dm", from_user_id, to_user_id, content] ->
      Ok(SendMessage(from_user_id, to_user_id, content))

    ["messages", user_id] -> Ok(GetMessages(user_id))

    ["stats"] -> Ok(GetStats)

    ["help"] | [] -> Ok(Help)

    _ -> Error("Unknown command")
  }
}

fn execute_command(base_url: String, command: ClientCommand) -> Nil {
  case command {
    GenerateKeys -> {
      io.println("\n=== Generating RSA-2048 Key Pair ===\n")
      case signature.generate_keypair() {
        Ok(keypair) -> {
          io.println("✓ Key pair generated successfully!\n")
          io.println("Public Key (share this when registering):")
          io.println(keypair.public_key)
          io.println("\nPrivate Key (keep this secret!):")
          io.println(keypair.private_key)
          io.println(
            "\nSave these keys securely. You'll need the private key to sign posts.",
          )
          io.println(
            "\nTo register: gleam run -m crypto_client register <username> \"<public_key>\"",
          )
        }
        Error(err) -> {
          io.println("✗ Key generation failed: " <> err)
        }
      }
    }

    Register(username, public_key) -> {
      io.println("\n=== Registering User ===" <> "\n")
      let body = "username=" <> username <> "&public_key=" <> public_key
      make_post_request(base_url <> "/users", body)
    }

    GetPublicKey(user_id) -> {
      io.println("\n=== Getting Public Key ===\n")
      make_get_request(base_url <> "/users/" <> user_id <> "/publickey")
    }

    CreatePost(user_id, subreddit_id, title, content, private_key) -> {
      io.println("\n=== Creating Post with Digital Signature ===\n")

      // Create the data to sign: just content (matching sign.gleam and demo)
      let data_to_sign = content

      // Sign the data
      case signature.sign(data_to_sign, private_key) {
        Ok(sig) -> {
          io.println("✓ Post signed successfully")
          io.println("Signature: " <> string.slice(sig, 0, 50) <> "...\n")

          let body =
            "user_id="
            <> user_id
            <> "&title="
            <> title
            <> "&content="
            <> content
            <> "&signature="
            <> sig

          make_post_request(
            base_url <> "/subreddits/" <> subreddit_id <> "/posts",
            body,
          )
        }
        Error(err) -> {
          io.println("✗ Signing failed: " <> err)
          io.println("Cannot create post without valid signature")
        }
      }
    }

    CreateSubreddit(user_id, name, description) -> {
      io.println("\n=== Creating Subreddit ===\n")
      let body =
        "user_id="
        <> user_id
        <> "&name="
        <> name
        <> "&description="
        <> description
      make_post_request(base_url <> "/subreddits", body)
    }

    JoinSubreddit(user_id, subreddit_id) -> {
      io.println("\n=== Joining Subreddit ===\n")
      make_put_request(
        base_url <> "/users/" <> user_id <> "/subscriptions/" <> subreddit_id,
      )
    }

    LeaveSubreddit(user_id, subreddit_id) -> {
      io.println("\n=== Leaving Subreddit ===\n")
      make_delete_request(
        base_url <> "/users/" <> user_id <> "/subscriptions/" <> subreddit_id,
      )
    }

    CreateComment(user_id, post_id, content) -> {
      io.println("\n=== Creating Comment ===\n")
      let body = "user_id=" <> user_id <> "&content=" <> content
      make_post_request(base_url <> "/posts/" <> post_id <> "/comments", body)
    }

    VotePost(user_id, post_id, is_upvote) -> {
      io.println("\n=== Voting on Post ===\n")
      let vote_str = case is_upvote {
        True -> "true"
        False -> "false"
      }
      let body = "user_id=" <> user_id <> "&is_upvote=" <> vote_str
      make_post_request(base_url <> "/posts/" <> post_id <> "/votes", body)
    }

    VoteComment(user_id, comment_id, is_upvote) -> {
      io.println("\n=== Voting on Comment ===\n")
      let vote_str = case is_upvote {
        True -> "true"
        False -> "false"
      }
      let body = "user_id=" <> user_id <> "&is_upvote=" <> vote_str
      make_post_request(
        base_url <> "/comments/" <> comment_id <> "/votes",
        body,
      )
    }

    GetFeed(user_id) -> {
      io.println("\n=== Getting User Feed ===\n")
      make_get_request(base_url <> "/users/" <> user_id <> "/feed")
    }

    SendMessage(from_user_id, to_user_id, content) -> {
      io.println("\n=== Sending Direct Message ===\n")
      let body =
        "from_user_id="
        <> from_user_id
        <> "&to_user_id="
        <> to_user_id
        <> "&content="
        <> content
      make_post_request(base_url <> "/dms", body)
    }

    GetMessages(user_id) -> {
      io.println("\n=== Getting Direct Messages ===\n")
      make_get_request(base_url <> "/users/" <> user_id <> "/dms")
    }

    GetStats -> {
      io.println("\n=== Getting System Stats ===\n")
      make_get_request(base_url <> "/metrics")
    }

    Help -> print_help()
  }
}

fn make_post_request(url: String, body: String) -> Nil {
  case
    request.to(url)
    |> result.map(fn(req) {
      req
      |> request.set_method(http.Post)
      |> request.set_body(body)
      |> request.set_header("content-type", "application/x-www-form-urlencoded")
    })
  {
    Ok(req) -> {
      case httpc.send(req) {
        Ok(response) -> {
          io.println("Status: " <> int.to_string(response.status))
          io.println("Response:")
          io.println(response.body)
        }
        Error(_) -> io.println("✗ Request failed")
      }
    }
    Error(_) -> io.println("✗ Invalid URL")
  }
}

fn make_get_request(url: String) -> Nil {
  case
    request.to(url)
    |> result.map(fn(req) { req |> request.set_method(http.Get) })
  {
    Ok(req) -> {
      case httpc.send(req) {
        Ok(response) -> {
          io.println("Status: " <> int.to_string(response.status))
          io.println("Response:")
          io.println(response.body)
        }
        Error(_) -> io.println("✗ Request failed")
      }
    }
    Error(_) -> io.println("✗ Invalid URL")
  }
}

fn make_put_request(url: String) -> Nil {
  case
    request.to(url)
    |> result.map(fn(req) { req |> request.set_method(http.Put) })
  {
    Ok(req) -> {
      case httpc.send(req) {
        Ok(response) -> {
          io.println("Status: " <> int.to_string(response.status))
          io.println("Response:")
          io.println(response.body)
        }
        Error(_) -> io.println("✗ Request failed")
      }
    }
    Error(_) -> io.println("✗ Invalid URL")
  }
}

fn make_delete_request(url: String) -> Nil {
  case
    request.to(url)
    |> result.map(fn(req) { req |> request.set_method(http.Delete) })
  {
    Ok(req) -> {
      case httpc.send(req) {
        Ok(response) -> {
          io.println("Status: " <> int.to_string(response.status))
          io.println("Response:")
          io.println(response.body)
        }
        Error(_) -> io.println("✗ Request failed")
      }
    }
    Error(_) -> io.println("✗ Invalid URL")
  }
}

fn print_help() -> Nil {
  io.println("\n=== Reddit Clone Crypto Client ===\n")
  io.println("Usage: gleam run -m crypto_client <command> [args...]\n")
  io.println("Cryptographic Commands:")
  io.println(
    "  genkeys                                    - Generate RSA-2048 key pair",
  )
  io.println(
    "  getkey <user_id>                           - Get user's public key",
  )
  io.println("\nUser Commands:")
  io.println(
    "  register <username> <public_key>           - Register with public key",
  )
  io.println(
    "  feed <user_id>                             - Get personalized feed",
  )
  io.println("\nSubreddit Commands:")
  io.println("  create-subreddit <user_id> <name> <desc>   - Create subreddit")
  io.println("  join <user_id> <subreddit_id>              - Join subreddit")
  io.println("  leave <user_id> <subreddit_id>             - Leave subreddit")
  io.println("\nPost Commands (require private key):")
  io.println(
    "  post <user_id> <sub_id> <title> <content> <private_key> - Create signed post",
  )
  io.println("  upvote-post <user_id> <post_id>            - Upvote post")
  io.println("  downvote-post <user_id> <post_id>          - Downvote post")
  io.println("\nComment Commands:")
  io.println("  comment <user_id> <post_id> <content>      - Comment on post")
  io.println("  upvote-comment <user_id> <comment_id>      - Upvote comment")
  io.println("  downvote-comment <user_id> <comment_id>    - Downvote comment")
  io.println("\nMessaging Commands:")
  io.println(
    "  dm <from_user_id> <to_user_id> <content>   - Send direct message",
  )
  io.println("  messages <user_id>                         - Get messages")
  io.println("\nSystem Commands:")
  io.println(
    "  stats                                      - Get system statistics",
  )
  io.println("  help                                       - Show this help\n")
  io.println("Example Workflow:")
  io.println("  1. gleam run -m crypto_client genkeys")
  io.println("  2. gleam run -m crypto_client register alice \"<public_key>\"")
  io.println("  3. gleam run -m crypto_client getkey user_alice")
  io.println(
    "  4. gleam run -m crypto_client post user_alice r_general \"Title\" \"Content\" \"<private_key>\"",
  )
  io.println("")
}
