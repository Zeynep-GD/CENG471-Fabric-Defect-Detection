function summary16
v=readtable('variants.csv','TextType','string');a=readtable('dual.csv','TextType','string');
assert(height(a)==91&&isequaln(a,v(v.method=="dual",1:12)))
for file=["../dualstrict_seed42.csv","../dev14/gui_final_evaluation.csv"]
 q=readtable(file,'Delimiter',',','TextType','string','ReadVariableNames',true);
 if width(q)==4,xx=q{:,2:4};else,xx=q{:,3:5};end
 assert(isequal(q{:,1},a.id)&&isequal(xx,a{:,2:4}));disp(file+" identical")
end
rows=[];for m=unique(v.method,'stable')',rows=[rows;calc(m,v(v.method==m,:))];end
for file=["baseline","gabor","glcm","swap7","spots","lines","vert42","vert7","vert19","vert71","vert101"]
 if ~isfile(file+".csv"),continue;end
 u=readtable(file+".csv",'TextType','string');
 if file=="lines"||file=="spots"||startsWith(file,"vert")
  for m=unique(u.method,'stable')',rows=[rows;calc(m,u(u.method==m,:))];end
 else,rows=[rows;calc(file,u)];
 end
end
writetable(struct2table(rows),'scores.csv')
f=extractAfter(a.id,9);c=extractBetween(a.id,6,8);
groups=[];
for t=unique(f)',groups=[groups;calc("f"+t,a(f==t,:))];end
for t=unique(c)',groups=[groups;calc("c"+t,a(c==t,:))];end
for lim=[1 20 100 500 1000;20 100 500 1000 inf]
 groups=[groups;calc("size"+lim(1),a(a.gt>=lim(1)&a.gt<lim(2),:))];
end
[~,order]=sort(a.gt,'descend');
for n=[1 3 5 10]
 groups=[groups;calc("top"+n,a(order(1:n),:));calc("omit"+n,a(order(n+1:end),:))];
end
for m=["step4","dual","simple","local","ribbon"]
 u=v(v.method==m,:);groups=[groups;calc("no010_"+m,u(c~="010",:))];
end
writetable(struct2table(groups),'groups.csv')
end
function r=calc(m,x)
r.key=m;d=x(x.gt>0,:);n=x(x.gt==0,:);r.D=height(d);r.N=height(n);r.alarm=nnz(d.n);r.fa=nnz(n.n);
r.miss=r.D-r.alarm;r.tn=r.N-r.fa;r.acc=(r.alarm+r.tn)/height(x);r.prec=r.alarm/(r.alarm+r.fa);
r.rec=r.alarm/r.D;r.spec=r.tn/r.N;r.f1=2*r.alarm/(2*r.alarm+r.fa+r.miss);r.ba=(r.rec+r.spec)/2;
r.hit=nnz(d.tp);r.wrong=r.alarm-r.hit;r.i10=nnz(d.iou>=.1);r.i25=nnz(d.iou>=.25);r.i50=nnz(d.iou>=.5);r.i75=nnz(d.iou>=.75);
r.gc=sum(x.gc);r.gh=sum(x.gh);r.pc=sum(x.pc);r.ph=sum(x.ph);r.spurious=r.pc-r.ph;
r.gt=sum(x.gt);r.tp=sum(x.tp);r.fp=sum(x.fp);r.fn=r.gt-r.tp;r.out=sum(x.out);r.left=sum(x.left);
r.P=r.tp/(r.tp+r.fp);r.R=r.tp/r.gt;r.F=2*r.tp/(r.gt+r.tp+r.fp);r.J=r.tp/(r.gt+r.fp);
r.mP=mean(d.tp./d.n,'omitnan');r.mPzero=mean(d.tp./max(1,d.n));r.mR=mean(d.tp./d.gt);r.mF=mean(2*d.tp./(d.gt+d.n));r.mJ=mean(d.iou);
e=d.n-d.gt;rel=e./d.gt;r.bias=mean(e);r.mae=mean(abs(e));r.med=median(abs(e));r.mape=mean(abs(rel));r.medape=median(abs(rel));
r.a10=nnz(abs(rel)<=.1);r.a25=nnz(abs(rel)<=.25);r.a50=nnz(abs(rel)<=.5);r.under=nnz(e<0);r.over=nnz(e>0);r.under25=nnz(rel<-.25);r.over25=nnz(rel>.25);r.joint=nnz(abs(rel)<=.25 & d.iou>=.5);
end
