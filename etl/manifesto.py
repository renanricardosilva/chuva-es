"""Registro das cargas de dados na tabela manifesto_ingestao (o "CHANGELOG dos dados").

Cada arquivo carregado vira uma linha: de onde veio, o hash do conteúdo e o que ele mudou no banco.
Segue o padrão do ar.manifesto_ingestao do projeto ar-saude-es (ADR 0009).
"""
import hashlib

from sqlalchemy import text

INSERT_LOAD = text("""
    INSERT INTO manifesto_ingestao (executado_em, fonte, script, arquivo_origem, sha256, linhas,
                                    linhas_novas, linhas_alteradas, inicio_utc, fim_utc)
    VALUES (:executado_em, :fonte, :script, :arquivo_origem, :sha256, :linhas,
            :linhas_novas, :linhas_alteradas, :inicio_utc, :fim_utc);
""")


def file_sha256(path):
    """SHA-256 do conteúdo do arquivo: dois arquivos com o mesmo hash têm o mesmo conteúdo."""
    with open(path, 'rb') as file:
        return hashlib.file_digest(file, 'sha256').hexdigest()


def split_changes(existing, rows, key, value='valor'):
    """Separa as linhas de um arquivo entre novas e alteradas, comparando com o que já está no banco.

    existing: dicionário {chave: valor} do banco; key: função que devolve a chave de uma linha.
    As linhas iguais às do banco ficam de fora das duas listas: não precisam ser gravadas de novo.
    """
    new, changed = [], []
    for row in rows:
        row_key = key(row)
        if row_key not in existing:
            new.append(row)
        elif existing[row_key] != row[value]:
            changed.append(row)
    return new, changed


def register_load(conn, *, executed_at, source, script, path, rows, new, changed, start, end):
    """Grava uma linha no manifesto, na mesma transação dos dados: ou entram os dois, ou nenhum."""
    conn.execute(INSERT_LOAD, {
        'executado_em': executed_at,
        'fonte': source,
        'script': script,
        'arquivo_origem': path.name,
        'sha256': file_sha256(path),
        'linhas': len(rows),
        'linhas_novas': len(new),
        'linhas_alteradas': len(changed),
        'inicio_utc': start,
        'fim_utc': end,
    })
