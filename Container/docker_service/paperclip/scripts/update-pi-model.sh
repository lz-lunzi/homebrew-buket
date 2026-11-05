#!/bin/bash
# 更新 pi adapter 模型配置
# 用法: ./scripts/update-pi-model.sh [model]
# 示例: ./scripts/update-pi-model.sh openai/gpt-4.1
# 查看可用模型: docker exec paperclip-server pi --list-models

MODEL=${1:-"openai/gpt-4.1"}

echo "Updating pi adapter model to: $MODEL"

docker exec paperclip-postgres psql -U paperclip -d paperclip -c "
    UPDATE agents
    SET adapter_config = jsonb_set(
        COALESCE(adapter_config, '{}'::jsonb),
        '{model}',
        '\"$MODEL\"'::jsonb
    ),
    status = 'idle'
    WHERE adapter_type = 'pi_local';
"

echo "Done."
