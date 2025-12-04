// Crypto utilities for Reddit Clone
import gleam/bit_array
import rsa_keys

/// Sign data with a private key (RSA-2048 with SHA256)
pub fn sign(data: String, private_key_pem: String) -> Result(String, String) {
  let message = bit_array.from_string(data)
  
  case rsa_keys.sign_message_with_pem_string(message, private_key_pem) {
    Ok(signature) -> Ok(bit_array.base64_encode(signature, False))
    Error(_) -> Error("Failed to sign data")
  }
}

/// Verify a signature with a public key (RSA-2048 with SHA256)
pub fn verify(
  data: String,
  signature_b64: String,
  public_key_pem: String,
) -> Result(Bool, String) {
  let message = bit_array.from_string(data)
  
  case bit_array.base64_decode(signature_b64) {
    Ok(signature) -> {
      case
        rsa_keys.verify_message_with_pem_string(message, public_key_pem, signature)
      {
        Ok(is_valid) -> Ok(is_valid)
        Error(_) -> Error("Failed to verify signature")
      }
    }
    Error(_) -> Error("Invalid base64 signature")
  }
}
