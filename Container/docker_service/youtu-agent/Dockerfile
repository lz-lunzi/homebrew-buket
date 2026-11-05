FROM python:3.12-slim

# Install uv
RUN pip install --no-cache-dir uv

WORKDIR /youtu-agent

# Copy source code
COPY src/ /youtu-agent/

# Install Python dependencies
RUN uv sync

# Add venv to PATH
ENV PATH="/youtu-agent/.venv/bin:$PATH"

# Install frontend UI
COPY utu_agent_ui-0.3.0-py3-none-any.whl /tmp/
RUN uv pip install /tmp/utu_agent_ui-0.3.0-py3-none-any.whl && rm /tmp/utu_agent_ui-0.3.0-py3-none-any.whl

EXPOSE 8848

CMD ["python", "examples/svg_generator/main_web.py"]