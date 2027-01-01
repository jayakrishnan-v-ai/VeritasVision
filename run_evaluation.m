%RUN_EVALUATION  Make all result tables and graphs (Module 8).
vv_setup(); R = vv_evaluate();
fprintf('\n%-20s %8s %8s %8s %8s\n','Method','Acc','Edit','F1@50','Cost%');
for i=1:5, fprintf('%-20s %8.1f %8.1f %8.1f %8.1f\n',R.methods{i},R.M(i,:),R.cost(i)); end
