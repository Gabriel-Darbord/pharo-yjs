"
I tell that a transaction is over, and so are those that its observers began. `transactions` holds them all.
"
Class {
	#name : 'YAllTransactionsCleaned',
	#superclass : 'YDocumentEvent',
	#instVars : [
		'transactions'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'accessing' }
YAllTransactionsCleaned >> transactions [

	^ transactions
]

{ #category : 'accessing' }
YAllTransactionsCleaned >> transactions: aCollection [

	transactions := aCollection
]
