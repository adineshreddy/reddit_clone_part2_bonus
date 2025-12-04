// Sign utility for creating digital signatures
import argv
import gleam/bit_array
import gleam/io
import rsa_keys

pub fn main() {
  case argv.load().arguments {
    [content, private_key_pem] -> {
      let message = bit_array.from_string(content)

      let signature =
        rsa_keys.sign_message_with_pem_string(
          message: message,
          private_key_pem: private_key_pem,
        )

      case signature {
        Ok(sig) -> {
          let signature_b64 = bit_array.base64_encode(sig, False)
          io.println(signature_b64)
        }
        Error(_) -> io.println("SIGNING_FAILED")
      }
    }
    _ -> {
      io.println("Usage: gleam run -m sign <content> <private_key_pem>")
      io.println(
        "Example: gleam run -m sign 'Hello World' \"$(cat private_key.pem)\"",
      )
    }
  }
}
