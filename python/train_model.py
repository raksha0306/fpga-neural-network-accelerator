"""Train on CPU. Run all scripts from the repository root."""
import numpy as np
import torch
from torch import nn
from sklearn.datasets import load_iris
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler


def train():
    torch.manual_seed(42)
    torch.set_num_threads(1)
    iris = load_iris()
    rows = np.flatnonzero(iris.target > 0)
    train_ids, test_ids = train_test_split(
        rows, test_size=0.2, random_state=42, stratify=iris.target[rows])
    scaler = StandardScaler().fit(iris.data[train_ids])
    x = torch.tensor(scaler.transform(iris.data), dtype=torch.float32)
    y = torch.tensor(iris.target - 1, dtype=torch.long)
    model = nn.Sequential(nn.Linear(4, 3), nn.ReLU(), nn.Linear(3, 2))
    optimizer = torch.optim.Adam(model.parameters(), lr=0.02)
    criterion = nn.CrossEntropyLoss()
    for epoch in range(300):
        optimizer.zero_grad()
        loss = criterion(model(x[train_ids]), y[train_ids])
        loss.backward()
        optimizer.step()

    model.eval()
    with torch.no_grad():
        logits = model(x)
        pred = logits.argmax(1)
        for ids in (train_ids, test_ids):
            print(len(ids), 'correct', int((pred[ids] == y[ids]).sum()),
                  'loss', criterion(logits[ids], y[ids]).item())
        torch.save(model.state_dict(), 'models/iris.pt')
        np.savez('models/data.npz', train=x[train_ids], test=x[test_ids],
                 labels=y[test_ids], rows=test_ids, raw=iris.data[test_ids],
                 mean=scaler.mean_, std=scaler.scale_, float_logits=logits[test_ids],
                 train_correct=int((pred[train_ids] == y[train_ids]).sum()),
                 w1=model[0].weight.numpy(), b1=model[0].bias.numpy(),
                 w2=model[2].weight.numpy(), b2=model[2].bias.numpy())


if __name__ == '__main__':
    train()
