/// Represents a key pair with public and private keys
pub type KeyPair {
  KeyPair(public_key: String, private_key: String)
}

/// Generate an RSA-2048 key pair
pub fn generate_keypair() -> Result(KeyPair, String) {
  case do_generate_keypair() {
    Ok(#(public_key, private_key)) ->
      Ok(KeyPair(public_key: public_key, private_key: private_key))
    Error(reason) -> Error(reason)
  }
}

/// Sign data with a private key
pub fn sign(data: String, private_key: String) -> Result(String, String) {
  do_sign(data, private_key)
}

/// Verify a signature with a public key
pub fn verify(
  data: String,
  signature: String,
  public_key: String,
) -> Result(Bool, String) {
  do_verify(signature, data, public_key)
}

// FFI bindings to Erlang crypto functions
@external(erlang, "crypto_ffi", "generate_rsa_keypair")
fn do_generate_keypair() -> Result(#(String, String), String)

@external(erlang, "crypto_ffi", "sign_data")
fn do_sign(data: String, private_key: String) -> Result(String, String)

@external(erlang, "crypto_ffi", "verify_signature")
fn do_verify(
  data: String,
  signature: String,
  public_key: String,
) -> Result(Bool, String)
