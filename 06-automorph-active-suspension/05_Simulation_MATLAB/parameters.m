% model parameters

m=300
b=300
c=10000


% force gain

G=10000


% PID control gains

% proportional gain
kp=10

% derivative gain
kd=0.2

% integral gain
ki=0.5

% disturbance input
inputDataStructure.time=[0:0.01:10]

inputDataStructure.signals(1).values=sin(inputDataStructure.time)+0.2*randn(size(inputDataStructure.time));

%inputDataStructure.signals(1).values=ones(size(inputDataStructure.time))

inputDataStructure.signals(1).dimensions=1
