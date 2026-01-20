"""
Data Pipeline - Flyte Workflow Example

Demonstrates a typical ML data pipeline with:
- Data generation
- Data preprocessing
- Train/test split
- Model training
- Evaluation

Run locally:
    python data_pipeline.py

Run on Flyte cluster:
    pyflyte run --remote data_pipeline.py ml_pipeline --num_samples 1000
"""

from flytekit import task, workflow
from dataclasses import dataclass
from typing import Tuple
import random


@dataclass
class DatasetStats:
    """Statistics about a dataset."""
    num_samples: int
    num_features: int
    mean: float
    std: float


@dataclass
class ModelMetrics:
    """Model evaluation metrics."""
    accuracy: float
    precision: float
    recall: float


@task
def generate_data(num_samples: int, num_features: int = 4) -> Tuple[list, list]:
    """
    Generate synthetic classification data.

    Args:
        num_samples: Number of samples to generate
        num_features: Number of features per sample

    Returns:
        Tuple of (features, labels)
    """
    random.seed(42)

    features = []
    labels = []

    for _ in range(num_samples):
        # Generate random features
        sample = [random.gauss(0, 1) for _ in range(num_features)]
        features.append(sample)

        # Simple rule: label is 1 if sum of features > 0
        label = 1 if sum(sample) > 0 else 0
        labels.append(label)

    print(f"Generated {num_samples} samples with {num_features} features")
    return features, labels


@task
def compute_stats(features: list) -> DatasetStats:
    """
    Compute basic statistics on the dataset.

    Args:
        features: List of feature vectors

    Returns:
        DatasetStats with basic statistics
    """
    num_samples = len(features)
    num_features = len(features[0]) if features else 0

    # Flatten and compute stats
    all_values = [v for sample in features for v in sample]
    mean = sum(all_values) / len(all_values) if all_values else 0
    variance = sum((v - mean) ** 2 for v in all_values) / len(all_values) if all_values else 0
    std = variance ** 0.5

    stats = DatasetStats(
        num_samples=num_samples,
        num_features=num_features,
        mean=round(mean, 4),
        std=round(std, 4)
    )

    print(f"Dataset stats: {stats}")
    return stats


@task
def split_data(
    features: list,
    labels: list,
    train_ratio: float = 0.8
) -> Tuple[list, list, list, list]:
    """
    Split data into training and test sets.

    Args:
        features: Feature vectors
        labels: Labels
        train_ratio: Fraction of data for training

    Returns:
        Tuple of (train_features, train_labels, test_features, test_labels)
    """
    split_idx = int(len(features) * train_ratio)

    train_features = features[:split_idx]
    train_labels = labels[:split_idx]
    test_features = features[split_idx:]
    test_labels = labels[split_idx:]

    print(f"Split: {len(train_features)} train, {len(test_features)} test")
    return train_features, train_labels, test_features, test_labels


@task
def train_model(features: list, labels: list) -> dict:
    """
    Train a simple model (compute feature means per class).

    This is a simplified "model" that just computes the mean
    feature vector for each class. A real implementation would
    use sklearn or similar.

    Args:
        features: Training features
        labels: Training labels

    Returns:
        Model parameters as a dict
    """
    # Compute mean feature vector for each class
    class_0_features = [f for f, l in zip(features, labels) if l == 0]
    class_1_features = [f for f, l in zip(features, labels) if l == 1]

    def mean_vector(samples):
        if not samples:
            return [0] * len(features[0])
        num_features = len(samples[0])
        return [
            sum(s[i] for s in samples) / len(samples)
            for i in range(num_features)
        ]

    model = {
        "class_0_mean": mean_vector(class_0_features),
        "class_1_mean": mean_vector(class_1_features),
        "threshold": 0.0
    }

    print(f"Model trained on {len(features)} samples")
    return model


@task
def evaluate_model(
    model: dict,
    features: list,
    labels: list
) -> ModelMetrics:
    """
    Evaluate model on test data.

    Args:
        model: Trained model parameters
        features: Test features
        labels: True labels

    Returns:
        ModelMetrics with accuracy, precision, recall
    """
    def distance(a, b):
        return sum((x - y) ** 2 for x, y in zip(a, b)) ** 0.5

    def predict(sample):
        d0 = distance(sample, model["class_0_mean"])
        d1 = distance(sample, model["class_1_mean"])
        return 0 if d0 < d1 else 1

    predictions = [predict(f) for f in features]

    # Calculate metrics
    tp = sum(1 for p, l in zip(predictions, labels) if p == 1 and l == 1)
    fp = sum(1 for p, l in zip(predictions, labels) if p == 1 and l == 0)
    fn = sum(1 for p, l in zip(predictions, labels) if p == 0 and l == 1)
    correct = sum(1 for p, l in zip(predictions, labels) if p == l)

    accuracy = correct / len(labels) if labels else 0
    precision = tp / (tp + fp) if (tp + fp) > 0 else 0
    recall = tp / (tp + fn) if (tp + fn) > 0 else 0

    metrics = ModelMetrics(
        accuracy=round(accuracy, 4),
        precision=round(precision, 4),
        recall=round(recall, 4)
    )

    print(f"Evaluation: {metrics}")
    return metrics


@workflow
def ml_pipeline(
    num_samples: int = 500,
    train_ratio: float = 0.8
) -> ModelMetrics:
    """
    End-to-end ML pipeline workflow.

    Args:
        num_samples: Number of samples to generate
        train_ratio: Fraction of data for training

    Returns:
        Model evaluation metrics
    """
    # Generate data
    features, labels = generate_data(num_samples=num_samples)

    # Compute stats (runs in parallel with split)
    stats = compute_stats(features=features)

    # Split data
    train_X, train_y, test_X, test_y = split_data(
        features=features,
        labels=labels,
        train_ratio=train_ratio
    )

    # Train model
    model = train_model(features=train_X, labels=train_y)

    # Evaluate
    metrics = evaluate_model(model=model, features=test_X, labels=test_y)

    return metrics


if __name__ == "__main__":
    # Run locally for testing
    result = ml_pipeline(num_samples=200)
    print(f"\nFinal metrics: {result}")
