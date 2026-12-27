Extension { #name : 'YHistory' }

{ #category : '*Yjs-Tools' }
YHistory class >> exampleOfTwoAuthors [
	"Two people edit a text without a network, and one of them comes back as another client. Inspect the answer, and open the pane 'Compare'."

	<sampleInstance>
	| here there history |
	here := YDocument new.
	(here getText: 'text') add: 'Hello world'.
	(YPermanentUserData on: here) mapTo: 'user a'.
	there := YDocument fromUpdate: here asUpdate.
	history := self of: here.
	(YPermanentUserData on: there) mapTo: 'user b'.
	(there getText: 'text') removeFrom: 1 to: 6.
	(here getText: 'text') add: '!'.
	here applyUpdate: there asUpdate.
	there := YDocument fromUpdate: here asUpdate.
	(YPermanentUserData on: there) mapTo: 'user b'.
	(there getText: 'text') add: ' Bye'.
	here applyUpdate: there asUpdate.
	^ history
]

{ #category : '*Yjs-Tools' }
YHistory >> inspectionChanges: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Changes'>
	^ aBuilder instantiate: YHistoryPresenter on: self
]

{ #category : '*Yjs-Tools' }
YHistory >> inspectionComparison: aBuilder [

	<inspectorPresentationOrder: 1 title: 'Compare'>
	^ aBuilder instantiate: YHistoryComparisonPresenter on: self
]
