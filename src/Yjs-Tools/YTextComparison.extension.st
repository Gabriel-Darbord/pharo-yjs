Extension { #name : 'YTextComparison' }

{ #category : '*Yjs-Tools' }
YTextComparison >> inspectionSpans: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Who changed it'>
	^ aBuilder instantiate: YTextComparisonPresenter on: self
]
