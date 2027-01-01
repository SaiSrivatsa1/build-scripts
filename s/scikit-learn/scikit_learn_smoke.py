import numpy as np
from sklearn.linear_model import LinearRegression
from sklearn.metrics import r2_score
X = np.array([[0.0], [1.0], [2.0], [3.0]])
y = np.array([0.0, 2.0, 4.0, 6.0])
model = LinearRegression().fit(X, y)
pred = model.predict(X)
assert r2_score(y, pred) > 0.99
print("scikit-learn smoke ok")
