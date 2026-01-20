"""
Dynamic Workflow - Flyte Advanced Example

Demonstrates Flyte's dynamic workflow capabilities:
- Dynamic task generation based on input
- Map tasks for parallel processing
- Conditional execution

Run locally:
    python dynamic_workflow.py

Run on Flyte cluster:
    pyflyte run --remote dynamic_workflow.py process_batch --items '["a","b","c"]'
"""

from flytekit import task, workflow, dynamic, map_task
from typing import List


@task
def process_item(item: str) -> str:
    """Process a single item."""
    result = f"processed_{item.upper()}"
    print(f"Processing: {item} -> {result}")
    return result


@task
def aggregate_results(results: List[str]) -> str:
    """Aggregate all processed results."""
    combined = " | ".join(results)
    print(f"Aggregated {len(results)} results")
    return f"[{combined}]"


@task
def get_item_count(items: List[str]) -> int:
    """Count items."""
    return len(items)


@task
def process_large_batch(items: List[str]) -> str:
    """Process items when batch is large (>5 items)."""
    return f"BULK_PROCESSED: {len(items)} items"


@task
def process_small_batch(items: List[str]) -> str:
    """Process items individually when batch is small."""
    results = [f"processed_{item}" for item in items]
    return " | ".join(results)


@dynamic
def dynamic_processor(items: List[str]) -> str:
    """
    Dynamically process items based on count.

    This is a dynamic workflow that decides at runtime
    how to process the items based on the batch size.
    """
    count = len(items)
    print(f"Dynamic processor received {count} items")

    if count > 5:
        # For large batches, use bulk processing
        return process_large_batch(items=items)
    else:
        # For small batches, process individually and aggregate
        processed = [process_item(item=item) for item in items]
        return aggregate_results(results=processed)


@workflow
def process_batch(items: List[str]) -> str:
    """
    Process a batch of items using dynamic workflow.

    Args:
        items: List of items to process

    Returns:
        Aggregated result string
    """
    result = dynamic_processor(items=items)
    return result


@workflow
def parallel_process(items: List[str]) -> List[str]:
    """
    Process items in parallel using map_task.

    This demonstrates Flyte's map_task for parallel execution.

    Args:
        items: List of items to process

    Returns:
        List of processed results
    """
    # map_task runs process_item in parallel for each item
    results = map_task(process_item)(item=items)
    return results


if __name__ == "__main__":
    # Test with small batch (individual processing)
    print("=== Small Batch Test ===")
    small_result = process_batch(items=["apple", "banana", "cherry"])
    print(f"Result: {small_result}\n")

    # Test with large batch (bulk processing)
    print("=== Large Batch Test ===")
    large_result = process_batch(items=["a", "b", "c", "d", "e", "f", "g"])
    print(f"Result: {large_result}\n")

    # Test parallel processing
    print("=== Parallel Processing Test ===")
    parallel_result = parallel_process(items=["x", "y", "z"])
    print(f"Result: {parallel_result}")
