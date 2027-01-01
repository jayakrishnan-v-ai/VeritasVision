function vv_result_figures(R, cfg)
%VV_RESULT_FIGURES  Module 8. Save the result graphs as PNG files.
blue = [0.13 0.43 0.71]; gold = [0.90 0.62 0.12]; grey = [0.62 0.66 0.72]; out = @(n) fullfile(cfg.resultDir,n);
f = newFig(900,460); b = bar(R.M); c = {grey,gold,blue}; for i=1:3, set(b(i),'FaceColor',c{i},'EdgeColor','none'); end
set(gca,'XTickLabel',R.methods,'YLim',[0 112]); ylabel('Score (%)'); title('Repair strategies on 27 long videos');
legend({'Frame accuracy','Edit score','F1 at IoU 0.5'},'Location','northwest','Orientation','horizontal'); tidy(f,out('fig1_repair_comparison.png'));
f = newFig(700,460); plot(100*R.budget,R.B(:,1),'-o','Color',blue,'LineWidth',2,'MarkerFaceColor',blue); hold on
plot(100*R.budget,R.B(:,2),'-s','Color',gold,'LineWidth',2,'MarkerFaceColor',gold); hold off
xlabel('Budget (% of full re-check cost)'); ylabel('F1 at IoU 0.5 (%)'); title('Repair gain against computation budget');
legend({'Proposed (doubt-guided)','Random intervals'},'Location','southeast'); tidy(f,out('fig2_budget_curve.png'));
for k=1:2
    if k==1, C = R.Cm1; s = 'before repair'; else, C = R.Cm2; s = 'after repair'; end
    C = 100*C./repmat(max(sum(C,2),1),1,size(C,2)); n = size(C,1);
    f = newFig(720,620); imagesc(C,[0 100]); colormap([linspace(1,blue(1),64)' linspace(1,blue(2),64)' linspace(1,blue(3),64)']);
    for i=1:n, for j=1:n
        if C(i,j)>=0.5, if C(i,j)>55, tc = [1 1 1]; else, tc = [0.1 0.1 0.1]; end
            text(j,i,sprintf('%.0f',C(i,j)),'HorizontalAlignment','center','Color',tc); end
    end, end
    set(gca,'XTick',1:n,'YTick',1:n,'XTickLabel',R.classes,'YTickLabel',R.classes); xlabel('Predicted'); ylabel('True');
    title(['Frame confusion matrix (%) ' s]); tidy(f,out(sprintf('fig%d_confusion_%s.png',k+2,strrep(s,' ','_'))));
end
acc = nan(1,10); cen = 0.05:0.1:0.95;
for i=1:10, in = R.conf>(i-1)/10 & R.conf<=i/10; if sum(in)>=30, acc(i) = 100*mean(R.ok(in)); end, end
f = newFig(560,500); bar(100*cen,acc,1,'FaceColor',blue,'EdgeColor',[1 1 1]); hold on; plot([0 100],[0 100],'--','Color',gold,'LineWidth',2); hold off
axis([0 100 0 100]); xlabel('Calibrated confidence (%)'); ylabel('Real accuracy (%)'); title(sprintf('Reliability of confidence (ECE %.1f%%)',R.ece)); tidy(f,out('fig5_reliability.png'));
f = newFig(760,440); d = [R.claims(:,2) R.claims(:,3)]; b = bar(d); set(b(1),'FaceColor',grey,'EdgeColor','none'); set(b(2),'FaceColor',gold,'EdgeColor','none');
for i=1:3, for j=1:2, text(i+(j-1.5)*0.29,d(i,j)+max(d(:))*0.03,sprintf('%d',d(i,j)),'HorizontalAlignment','center'); end, end
set(gca,'XTickLabel',{'No revalidation','Re-verify all','Interval-aware'},'YLim',[0 max(d(:))*1.2]); ylabel('Number of claims'); title('Claim checking after repair');
legend({'Claims checked','Stale claims left'},'Location','northwest'); tidy(f,out('fig6_claims.png'));
f = newFig(640,440); b = bar(R.degraded); set(b(1),'FaceColor',grey,'EdgeColor','none'); set(b(2),'FaceColor',blue,'EdgeColor','none');
set(gca,'XTickLabel',{'Blocked view','Low light','Clean parts'},'YLim',[0 112]); ylabel('Frame accuracy (%)'); title('Where the repair helps');
legend({'Before repair','After repair'},'Location','northwest','Orientation','horizontal'); tidy(f,out('fig7_degraded_parts.png'));
end
function f = newFig(w,h)
f = figure('Visible','off','Color','w','Position',[80 80 w h],'PaperUnits','inches','PaperPosition',[0 0 w h]/100);
end
function tidy(f,file)
set(gca,'FontSize',10,'Box','off','TickDir','out'); print(f,'-dpng','-r150',file); close(f);
end
