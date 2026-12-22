{#
    Usa o nome do esquema configurado (staging, intermediate, marts) tal como está.
    Sem esta macro, o dbt juntaria o esquema do perfil ao configurado (staging_marts, por exemplo).
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
