"""
Hello World - Simple Flyte Workflow Example

This is the simplest possible Flyte workflow demonstrating:
- Task definition with @task decorator
- Workflow definition with @workflow decorator
- Basic input/output handling

Run locally:
    python hello_world.py

Run on Flyte cluster:
    pyflyte run --remote hello_world.py hello_world_wf --name "Flyte"
"""

from flytekit import task, workflow


@task
def say_hello(name: str) -> str:
    """A simple task that returns a greeting."""
    return f"Hello, {name}!"


@task
def add_excitement(message: str) -> str:
    """Add some excitement to the message."""
    return f"{message} Welcome to Flyte! 🚀"


@workflow
def hello_world_wf(name: str = "World") -> str:
    """
    A simple workflow that greets someone.

    Args:
        name: The name to greet (default: "World")

    Returns:
        A greeting message with excitement
    """
    greeting = say_hello(name=name)
    result = add_excitement(message=greeting)
    return result


if __name__ == "__main__":
    # Run locally for testing
    print(hello_world_wf(name="Flyte Developer"))
