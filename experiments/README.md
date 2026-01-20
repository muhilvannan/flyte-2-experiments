# Flyte Experiments

Example workflows to run on your local Flyte cluster.

## Setup

```bash
# Install Python dependencies
cd experiments
pip install -r requirements.txt
```

## Examples

### 1. Hello World (`hello_world.py`)
Simple workflow demonstrating basic Flyte concepts.

```bash
# Run locally
python hello_world.py

# Run on Flyte cluster
pyflyte run --remote hello_world.py hello_world_wf --name "Developer"
```

### 2. Data Pipeline (`data_pipeline.py`)
ML pipeline with data generation, training, and evaluation.

```bash
# Run locally
python data_pipeline.py

# Run on Flyte cluster
pyflyte run --remote data_pipeline.py ml_pipeline --num_samples 1000
```

### 3. Dynamic Workflow (`dynamic_workflow.py`)
Advanced example with dynamic task generation and parallel processing.

```bash
# Run locally
python dynamic_workflow.py

# Run on Flyte cluster (small batch - individual processing)
pyflyte run --remote dynamic_workflow.py process_batch --items '["a","b","c"]'

# Run on Flyte cluster (large batch - bulk processing)
pyflyte run --remote dynamic_workflow.py process_batch --items '["a","b","c","d","e","f","g"]'

# Run parallel map task
pyflyte run --remote dynamic_workflow.py parallel_process --items '["x","y","z"]'
```

## Register Workflows

To register all workflows to the Flyte cluster:

```bash
# Register to development domain
pyflyte register --project flytesnacks --domain development .

# Or register specific file
pyflyte register --project flytesnacks --domain development hello_world.py
```

## Flyte Console

After running workflows, view them in the Flyte Console:
- Docker Compose: http://localhost:8080
- Kind: http://localhost:30080

## Workflow DAG Visualization

```
hello_world_wf:
  say_hello ──► add_excitement ──► output

ml_pipeline:
  generate_data ─┬─► compute_stats
                 │
                 └─► split_data ──► train_model ──► evaluate_model ──► output

process_batch (dynamic):
  items ──► dynamic_processor ─┬─► [small] process_item(s) ──► aggregate
                               │
                               └─► [large] process_large_batch ──► output
```
