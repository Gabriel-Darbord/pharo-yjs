Extension { #name : 'YHistory' }

{ #category : '*Yjs-Tools' }
YHistory >> inspectionChanges: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Changes'>
	^ aBuilder instantiate: YHistoryPresenter on: self
]
