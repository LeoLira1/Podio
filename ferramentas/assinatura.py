"""Cria a assinatura do APK a partir da frase secreta ASSINATURA_FRASE.

A mesma frase sempre gera a mesma chave e o mesmo certificado, byte a byte. Por
isso basta guardar a frase: não existe arquivo de chave para perder ou vazar.
A chave só existe na máquina temporária do GitHub, durante a compilação.

Uso: ASSINATURA_FRASE=... PODIO_KEYSTORE_SENHA=... python3 assinatura.py saida.p12
"""
import datetime
import os
import sys

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.kdf.scrypt import Scrypt
from cryptography.hazmat.primitives.serialization import pkcs12

ORDEM_P256 = 0xFFFFFFFF00000000FFFFFFFFFFFFFFFFBCE6FAADA7179E84F3B9CAC2FC632551


def main():
    frase = " ".join(os.environ["ASSINATURA_FRASE"].split())
    if len(frase) < 20:
        sys.exit("A ASSINATURA_FRASE precisa ter pelo menos 20 letras.")
    # O certificado é público (vai no APK), então a frase precisa ser cara de adivinhar.
    segredo = Scrypt(salt=b"podio/assinatura/v1", length=48, n=2**17, r=8, p=1).derive(frase.encode())
    chave = ec.derive_private_key(int.from_bytes(segredo, "big") % (ORDEM_P256 - 1) + 1, ec.SECP256R1())
    nome = x509.Name([x509.NameAttribute(x509.NameOID.COMMON_NAME, "Podio")])
    certificado = (
        x509.CertificateBuilder()
        .subject_name(nome).issuer_name(nome)
        .public_key(chave.public_key()).serial_number(1)
        .not_valid_before(datetime.datetime(2026, 1, 1)).not_valid_after(datetime.datetime(2100, 1, 1))
        .sign(chave, hashes.SHA256(), ecdsa_deterministic=True)
    )
    if len(sys.argv) > 1:
        senha = os.environ["PODIO_KEYSTORE_SENHA"].encode()
        with open(os.open(sys.argv[1], os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "wb") as f:
            f.write(pkcs12.serialize_key_and_certificates(b"podio", chave, certificado, None, serialization.BestAvailableEncryption(senha)))
    print(certificado.fingerprint(hashes.SHA256()).hex())


main()
