-- 07_usuario_leitura.sql
-- Acesso somente leitura ao contrato (esquema marts), para os produtos que consomem o banco (ADR 0009, #122).
-- Rode uma vez, como dono do banco:  psql -U postgres -d ambiental_es -f sql/07_usuario_leitura.sql
-- Pode ser rodado de novo sem efeito colateral.
--
-- SEM SENHA NESTE ARQUIVO. Depois de rodar, defina a senha pelo próprio psql, que a pede sem mostrar na tela
-- e sem gravá-la no histórico:  psql -U postgres -d ambiental_es -c "\password boletim"
-- Enquanto a senha não for definida, o usuário existe, mas não consegue entrar.

SET client_encoding = 'UTF8';

-- O grupo tem a permissão; cada produto tem o seu usuário dentro do grupo
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'leitura_contrato') THEN
        CREATE ROLE leitura_contrato NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'boletim') THEN
        CREATE ROLE boletim LOGIN;
    END IF;
END
$$;

GRANT leitura_contrato TO boletim;

-- Segunda trava, além das permissões: as sessões deste usuário já começam em modo somente leitura
ALTER ROLE boletim SET default_transaction_read_only = on;

CREATE SCHEMA IF NOT EXISTS marts;
GRANT USAGE ON SCHEMA marts TO leitura_contrato;
GRANT SELECT ON ALL TABLES IN SCHEMA marts TO leitura_contrato;

-- O dbt recria as tabelas a cada build, e a tabela nova nasce sem as permissões da antiga.
-- Esta regra dá a leitura automaticamente a toda tabela que o dono do banco criar em marts.
ALTER DEFAULT PRIVILEGES IN SCHEMA marts GRANT SELECT ON TABLES TO leitura_contrato;
